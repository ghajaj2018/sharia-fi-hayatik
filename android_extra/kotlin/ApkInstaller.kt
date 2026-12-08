package org.waqf.sharia_fi_hayatik

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.net.Uri
import android.os.Build
import android.provider.Settings
import java.io.File

/**
 * أمر المالك (٦ ديسمبر): «عندما أريد تحديث التطبيق يثبّت لي آخر نسخة محدّثة برقم إصدارها».
 * التطبيق ينزّل ملف أحدث إصدار بنفسه، ثم يفتح نافذة التثبيت في أندرويد مباشرة (بطريقة PackageInstaller
 * الرسمية)، فيضغط المستخدم «تحديث» مرة واحدة، وتبقى بياناته. لا يُثبَّت شيء دون موافقته.
 */
object ApkInstaller {
    /** هل سمح المستخدم للتطبيق بتثبيت التحديثات؟ (أندرويد ٨ فأحدث يطلب إذناً مرة واحدة) */
    fun canInstall(c: Context): Boolean =
        Build.VERSION.SDK_INT < 26 || c.packageManager.canRequestPackageInstalls()

    /** يفتح صفحة «السماح من هذا المصدر» لهذا التطبيق. */
    fun openPermission(c: Context) {
        val i = if (Build.VERSION.SDK_INT >= 26)
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${c.packageName}"))
        else Intent(Settings.ACTION_SECURITY_SETTINGS)
        c.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }

    /** يكتب الملف في جلسة تثبيت ويرسلها؛ أندرويد يعرض نافذة التأكيد للمستخدم. */
    fun install(c: Context, path: String): Boolean {
        val f = File(path)
        if (!f.exists() || f.length() < 1_000_000) return false
        val pi = c.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(c.packageName)
        if (Build.VERSION.SDK_INT >= 31) params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_REQUIRED)
        val id = pi.createSession(params)
        pi.openSession(id).use { s ->
            s.openWrite("update.apk", 0, f.length()).use { out ->
                f.inputStream().use { it.copyTo(out, 1 shl 16) }
                s.fsync(out)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            val status = PendingIntent.getBroadcast(c, 8400, Intent(c, InstallStatusReceiver::class.java), flags)
            s.commit(status.intentSender)
        }
        return true
    }
}

/** يستقبل حال التثبيت: إن احتاج موافقة المستخدم فتح له نافذة التأكيد. */
class InstallStatusReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.getIntExtra(PackageInstaller.EXTRA_STATUS, -999) == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            @Suppress("DEPRECATION")
            val confirm: Intent? = if (Build.VERSION.SDK_INT >= 33) i.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java) else i.getParcelableExtra(Intent.EXTRA_INTENT)
            confirm?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)?.let { c.startActivity(it) }
        }
    }
}
