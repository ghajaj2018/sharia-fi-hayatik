package org.waqf.sharia_fi_hayatik

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build

/**
 * الصامت بعد الأذان (أمر المالك ٣ ديسمبر): عند وقت كل صلاة (بعد انتهاء الأذان) يتحوّل الهاتف إلى الصامت،
 * ثم يعود إلى وضعه السابق بعد المدة التي اختارها المستخدم. يحتاج إذن «عدم الإزعاج» مرة واحدة.
 * لا يُرجِع الصوت إلا إذا كان التطبيق هو الذي أسكته، فلا يغيّر اختيار المستخدم.
 */
class SilentReceiver : BroadcastReceiver() {
    companion object {
        const val ON = "org.waqf.sharia_fi_hayatik.SILENT_ON"
        const val OFF = "org.waqf.sharia_fi_hayatik.SILENT_OFF"
        private const val PREFS = "waqf_silent"
        private const val MAX = 40

        fun hasAccess(c: Context): Boolean {
            if (Build.VERSION.SDK_INT < 23) return true
            val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.isNotificationPolicyAccessGranted
        }

        fun ringerMode(c: Context): Int = (c.getSystemService(Context.AUDIO_SERVICE) as AudioManager).ringerMode

        private fun pi(c: Context, action: String, i: Int): PendingIntent {
            val it = Intent(c, SilentReceiver::class.java).setAction(action)
            val code = (if (action == ON) 8100 else 8200) + i
            return PendingIntent.getBroadcast(c, code, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }

        private fun set(am: AlarmManager, at: Long, p: PendingIntent) {
            if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, p)
            } else if (Build.VERSION.SDK_INT >= 23) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, p)
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, at, p)
            }
        }

        /** يرتّب فترات الصامت [(بداية، نهاية) بالملّي ثانية]؛ والقائمة الفارغة تلغي الترتيب. */
        fun schedule(c: Context, slots: List<Pair<Long, Long>>): Int {
            val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (i in 0 until MAX) {
                am.cancel(pi(c, ON, i))
                am.cancel(pi(c, OFF, i))
            }
            val now = System.currentTimeMillis()
            var n = 0
            for ((i, s) in slots.take(MAX).withIndex()) {
                if (s.second <= now) continue
                set(am, maxOf(s.first, now + 1000), pi(c, ON, i))
                set(am, s.second, pi(c, OFF, i))
                n++
            }
            return n
        }

        /** تجربة: صامت الآن حتى [until]. */
        fun applyNow(c: Context, until: Long): Boolean {
            if (!silence(c)) return false
            set(c.getSystemService(Context.ALARM_SERVICE) as AlarmManager, until, pi(c, OFF, MAX))
            return true
        }

        private fun silence(c: Context): Boolean {
            if (!hasAccess(c)) return false
            val a = c.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (a.ringerMode != AudioManager.RINGER_MODE_SILENT) {
                p.edit().putInt("prev", a.ringerMode).putBoolean("ours", true).apply()
                a.ringerMode = AudioManager.RINGER_MODE_SILENT
            }
            return true
        }

        private fun restore(c: Context) {
            val p = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (!p.getBoolean("ours", false)) return
            val a = c.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            if (a.ringerMode == AudioManager.RINGER_MODE_SILENT && hasAccess(c)) {
                a.ringerMode = p.getInt("prev", AudioManager.RINGER_MODE_NORMAL)
            }
            p.edit().putBoolean("ours", false).apply()
        }
    }

    override fun onReceive(c: Context, i: Intent) {
        try {
            when (i.action) {
                ON -> silence(c)
                OFF -> restore(c)
            }
        } catch (e: Exception) {
        }
    }
}
