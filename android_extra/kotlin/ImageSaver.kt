package org.waqf.sharia_fi_hayatik

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.StrictMode
import android.provider.MediaStore
import java.io.File

/**
 * «البطاقات الدعوية» (أمر المالك ٢٠ ديسمبر): حفظ صورة البطاقة في معرض الهاتف (مجلد Pictures/الشريعة في حياتك)،
 * ومشاركتها بواتساب وغيره. أندرويد ١٠ فما فوق عبر MediaStore بلا إذن، وأندرويد ٩ فما دونه بإذن التخزين.
 */
object ImageSaver {
    private const val DIR = "الشريعة في حياتك"

    /** رابط الصورة بعد حفظها، أو "perm" إن طُلب الإذن الآن، أو null عند الفشل. */
    fun save(a: Activity, path: String, name: String): String? {
        val f = File(path)
        if (!f.exists()) return null
        return if (Build.VERSION.SDK_INT >= 29) {
            val r = a.contentResolver
            val v = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/" + DIR)
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = r.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v) ?: return null
            r.openOutputStream(uri)?.use { out -> f.inputStream().use { it.copyTo(out) } } ?: return null
            v.clear()
            v.put(MediaStore.Images.Media.IS_PENDING, 0)
            r.update(uri, v, null, null)
            uri.toString()
        } else {
            if (Build.VERSION.SDK_INT >= 23 && a.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                a.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 8502)
                return "perm"
            }
            @Suppress("DEPRECATION")
            val d = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), DIR)
            d.mkdirs()
            val out = File(d, name)
            f.copyTo(out, overwrite = true)
            MediaScannerConnection.scanFile(a, arrayOf(out.path), arrayOf("image/png"), null)
            Uri.fromFile(out).toString()
        }
    }

    fun share(a: Activity, uri: String): Boolean = try {
        if (uri.startsWith("file:")) StrictMode.setVmPolicy(StrictMode.VmPolicy.Builder().build())
        val i = Intent(Intent.ACTION_SEND).setType("image/png")
            .putExtra(Intent.EXTRA_STREAM, Uri.parse(uri))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        a.startActivity(Intent.createChooser(i, "مشاركة البطاقة"))
        true
    } catch (e: Exception) {
        false
    }
}
