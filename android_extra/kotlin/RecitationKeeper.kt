package org.waqf.sharia_fi_hayatik

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * أمر المالك (١٨ ديسمبر ٤:٤٢ ص): «اذا شاشة التليفون طفت تتوقف القراءة».
 * خدمة أمامية تُبقي التطبيق حيّاً أثناء تلاوة القرآن والشاشة مطفأة، مع إشعار فيه زر «إيقاف التلاوة».
 * الصوت نفسه يبقى في مشغّل التطبيق؛ هذه الخدمة تمنع النظام من تجميده فقط.
 */
object RecitationKeeper {
    const val CH = "recitation_v1"
    const val STOP = "org.waqf.RECITATION_STOP"
    /** يُستدعى عند ضغط «إيقاف التلاوة» في الإشعار ليوقف التطبيق المشغّل. */
    var onStop: (() -> Unit)? = null

    fun start(c: Context, title: String) {
        val i = Intent(c, RecitationService::class.java).putExtra("title", title)
        try {
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
        } catch (e: Exception) {
        }
    }

    fun stop(c: Context) {
        c.stopService(Intent(c, RecitationService::class.java))
    }

    fun notification(c: Context, title: String): Notification {
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CH) == null) {
                val ch = NotificationChannel(CH, "تلاوة القرآن", NotificationManager.IMPORTANCE_LOW)
                ch.description = "يبقى ظاهراً أثناء الاستماع للقرآن حتى لا تتوقف التلاوة عند إطفاء الشاشة"
                ch.setSound(null, null)
                ch.enableVibration(false)
                nm.createNotificationChannel(ch)
            }
        }
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CH) else Notification.Builder(c)
        val open = c.packageManager.getLaunchIntentForPackage(c.packageName)
        b.setSmallIcon(c.applicationInfo.icon)
            .setContentTitle("تلاوة القرآن")
            .setContentText(title)
            .setOngoing(true)
            .setShowWhen(false)
        if (open != null) b.setContentIntent(PendingIntent.getActivity(c, 8490, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        val stopPi = PendingIntent.getService(c, 8491, Intent(c, RecitationService::class.java).setAction(STOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        b.addAction(0, "إيقاف التلاوة", stopPi)
        return b.build()
    }
}

class RecitationService : Service() {
    private var lock: PowerManager.WakeLock? = null

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, flags: Int, startId: Int): Int {
        if (i?.action == RecitationKeeper.STOP) {
            try { RecitationKeeper.onStop?.invoke() } catch (e: Exception) {}
            finish()
            return START_NOT_STICKY
        }
        val n = RecitationKeeper.notification(this, i?.getStringExtra("title") ?: "")
        if (Build.VERSION.SDK_INT >= 29) startForeground(8492, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(8492, n)
        if (lock == null) {
            // قفل جزئي: المعالج يبقى يعمل والشاشة مطفأة (بحدّ أقصى ٣ ساعات احتياطاً)
            lock = (getSystemService(Context.POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sharia:recitation").apply { acquire(3 * 60 * 60 * 1000L) }
        }
        return START_NOT_STICKY
    }

    private fun finish() {
        if (Build.VERSION.SDK_INT >= 24) stopForeground(Service.STOP_FOREGROUND_REMOVE) else @Suppress("DEPRECATION") stopForeground(true)
        stopSelf()
    }

    override fun onDestroy() {
        try { lock?.let { if (it.isHeld) it.release() } } catch (e: Exception) {}
        lock = null
        super.onDestroy()
    }
}
