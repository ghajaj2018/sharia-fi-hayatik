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
 * «تحميل المصحف PDF» (أمر المالك ١٩ ديسمبر ١٢:٢٧ م): يحفظ ملف المصحف في مجلد «التنزيلات» بالهاتف،
 * ثم يفتحه أو يشاركه. أندرويد ١٠ فما فوق: عبر MediaStore بلا إذن. أندرويد ٩ فما دونه: يطلب إذن التخزين مرة واحدة.
 */
object PdfSaver {
    /** رابط الملف بعد حفظه، أو "perm" إن طُلب الإذن الآن، أو null عند الفشل. */
    fun save(a: Activity, path: String, name: String): String? {
        val f = File(path)
        if (!f.exists()) return null
        return if (Build.VERSION.SDK_INT >= 29) {
            val r = a.contentResolver
            val v = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = r.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, v) ?: return null
            r.openOutputStream(uri)?.use { out -> f.inputStream().use { it.copyTo(out, 1 shl 16) } } ?: return null
            v.clear()
            v.put(MediaStore.Downloads.IS_PENDING, 0)
            r.update(uri, v, null, null)
            uri.toString()
        } else {
            if (Build.VERSION.SDK_INT >= 23 && a.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) {
                a.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), 8501)
                return "perm"
            }
            @Suppress("DEPRECATION")
            val d = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
            d.mkdirs()
            val out = File(d, name)
            f.copyTo(out, overwrite = true)
            MediaScannerConnection.scanFile(a, arrayOf(out.path), arrayOf("application/pdf"), null)
            Uri.fromFile(out).toString()
        }
    }

    /** على أندرويد ٩ فما دونه الرابط file://، فيُسمح به لهذا الفتح وحده. */
    private fun allowFileUri(uri: String) {
        if (uri.startsWith("file:")) StrictMode.setVmPolicy(StrictMode.VmPolicy.Builder().build())
    }

    fun open(a: Activity, uri: String): Boolean = try {
        allowFileUri(uri)
        val i = Intent(Intent.ACTION_VIEW).setDataAndType(Uri.parse(uri), "application/pdf")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        a.startActivity(Intent.createChooser(i, "فتح المصحف"))
        true
    } catch (e: Exception) {
        false
    }

    fun share(a: Activity, uri: String): Boolean = try {
        allowFileUri(uri)
        val i = Intent(Intent.ACTION_SEND).setType("application/pdf")
            .putExtra(Intent.EXTRA_STREAM, Uri.parse(uri))
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        a.startActivity(Intent.createChooser(i, "مشاركة المصحف أو حفظه"))
        true
    } catch (e: Exception) {
        false
    }
}
