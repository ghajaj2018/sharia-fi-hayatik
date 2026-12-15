package org.waqf.sharia_fi_hayatik

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * مصغّرة مواقيت الصلاة على شاشة الهاتف (أمر المالك ٣ ديسمبر): البطاقة الخضراء نفسها التي في الرئيسية.
 * التطبيق يحفظ مواقيت ٧ أيام قادمة (نصوصاً جاهزة بالأرقام العربية)، والمصغّرة تختار اليوم والصلاة القادمة،
 * وتحدّث نفسها عند كل صلاة وعند منتصف الليل.
 */
class PrayerWidget : AppWidgetProvider() {
    companion object {
        private const val PREFS = "waqf_widget"
        const val TICK = "org.waqf.sharia_fi_hayatik.WIDGET_TICK"
        private val names = intArrayOf(R.id.w_n0, R.id.w_n1, R.id.w_n2, R.id.w_n3, R.id.w_n4, R.id.w_n5)
        private val times = intArrayOf(R.id.w_t0, R.id.w_t1, R.id.w_t2, R.id.w_t3, R.id.w_t4, R.id.w_t5)
        private val cells = intArrayOf(R.id.w_c0, R.id.w_c1, R.id.w_c2, R.id.w_c3, R.id.w_c4, R.id.w_c5)

        fun save(c: Context, json: String) {
            c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("data", json).apply()
            refresh(c)
        }

        private fun ar(n: Long): String = n.toString().map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")

        /** مدة بالساعات والدقائق: «٤ س و٥٤ د»، أو «٥٤ د»، أو «أقل من دقيقة». */
        fun dur(ms: Long): String {
            val m = ms / 60_000L
            val h = m / 60
            val mm = m % 60
            return when {
                h > 0 && mm > 0 -> "${ar(h)} س و${ar(mm)} د"
                h > 0 -> "${ar(h)} س"
                mm > 0 -> "${ar(mm)} د"
                else -> "أقل من دقيقة"
            }
        }

        fun count(c: Context): Int = AppWidgetManager.getInstance(c).getAppWidgetIds(ComponentName(c, PrayerWidget::class.java)).size

        fun refresh(c: Context) {
            val m = AppWidgetManager.getInstance(c)
            val ids = m.getAppWidgetIds(ComponentName(c, PrayerWidget::class.java))
            if (ids.isNotEmpty()) update(c, m, ids)
        }

        private fun tickAt(c: Context, at: Long) {
            val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val p = PendingIntent.getBroadcast(c, 8300, Intent(c, PrayerWidget::class.java).setAction(TICK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            am.set(AlarmManager.RTC, at, p) // RTC بلا إيقاظ: يُسلَّم حين يكون الهاتف مستيقظاً، فلا يستهلك البطارية
        }

        /**
         * أمر المالك (١٥ ديسمبر ٤:٤١ م): «مواقيت الصلاة غير ظاهرة على شاشة الهاتف» — الأوقات كانت تُقصّ من الأسفل.
         * فالبطاقة تُبنى لكل مصغّرة بحسب ارتفاعها: إن كانت قصيرة أُخفي سطر التاريخ الميلادي وسطر «مضى على الأذان»
         * حتى تظهر الأوقات الستة كاملة.
         */
        fun update(c: Context, m: AppWidgetManager, ids: IntArray) {
            for (id in ids) {
                val h = try { m.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) } catch (e: Exception) { 0 }
                m.updateAppWidget(id, build(c, h in 1..159))
            }
        }

        private fun build(c: Context, compact: Boolean): RemoteViews {
            val v = RemoteViews(c.packageName, R.layout.prayer_widget)
            val open = c.packageManager.getLaunchIntentForPackage(c.packageName)
            if (open != null) {
                v.setOnClickPendingIntent(R.id.w_root, PendingIntent.getActivity(c, 8301, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            }
            val now = System.currentTimeMillis()
            val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(now))
            try {
                val data = JSONObject(c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("data", "{}") ?: "{}")
                val days = data.optJSONArray("days")
                var di = -1
                if (days != null) for (i in 0 until days.length()) if (days.getJSONObject(i).optString("d") == today) { di = i; break }
                if (di < 0 || days == null) {
                    v.setTextViewText(R.id.w_place, data.optString("place", "تطبيق الشريعة في حياتك"))
                    v.setTextViewText(R.id.w_next, "افتح التطبيق لتحديث المواقيت")
                } else {
                    val d = days.getJSONObject(di)
                    val t = d.getJSONArray("t")
                    v.setTextViewText(R.id.w_place, data.optString("place"))
                    v.setTextViewText(R.id.w_hijri, d.optString("hijri"))
                    v.setTextViewText(R.id.w_greg, d.optString("greg"))
                    // الصلاة القادمة (الشروق ليس صلاة)، وإن انقضت صلوات اليوم فالفجر غداً
                    var next = -1
                    for (i in 0 until t.length()) {
                        val x = t.getJSONObject(i)
                        if (x.optString("k") != "sunrise" && x.getLong("ms") > now) { next = i; break }
                    }
                    var nextName: String
                    var nextTime: String
                    var nextMs: Long
                    if (next >= 0) {
                        val x = t.getJSONObject(next); nextName = x.getString("n"); nextTime = x.getString("s"); nextMs = x.getLong("ms")
                    } else if (di + 1 < days.length()) {
                        val x = days.getJSONObject(di + 1).getJSONArray("t").getJSONObject(0); nextName = x.getString("n"); nextTime = x.getString("s"); nextMs = x.getLong("ms")
                    } else {
                        nextName = ""; nextTime = ""; nextMs = now + 3600_000L
                    }
                    v.setTextViewText(R.id.w_next, if (nextName.isEmpty()) "افتح التطبيق لتحديث المواقيت" else "الصلاة القادمة: $nextName  $nextTime")
                    // كم مضى على آخر أذان، وكم بقي على القادم (أمر المالك ٥ ديسمبر)
                    var prevName = ""; var prevMs = 0L
                    for (i in 0 until t.length()) {
                        val x = t.getJSONObject(i)
                        if (x.optString("k") != "sunrise" && x.getLong("ms") <= now) { prevName = x.getString("n"); prevMs = x.getLong("ms") }
                    }
                    if (prevMs == 0L && di > 0) {
                        val y = days.getJSONObject(di - 1).getJSONArray("t")
                        val x = y.getJSONObject(y.length() - 1); prevName = x.getString("n"); prevMs = x.getLong("ms")
                    }
                    // نصّ يُحسب من ساعة الهاتف ويُحدَّث كل دقيقة (أمر المالك ١١ ديسمبر: العدّادان كانا يظهران خطأً
                    // على جواله، لأن عدّاد النظام يُحسب من وقت تشغيل الهاتف، وبعض الجوالات تعيد عرض نسخة قديمة منه)
                    if (prevMs in 1..now) {
                        v.setTextViewText(R.id.w_since, "مضى على أذان $prevName ${dur(now - prevMs)}")
                        v.setViewVisibility(R.id.w_since, View.VISIBLE)
                    } else v.setViewVisibility(R.id.w_since, View.GONE)
                    if (nextName.isNotEmpty() && nextMs > now) {
                        v.setTextViewText(R.id.w_left, "بقي على $nextName ${dur(nextMs - now)}")
                        v.setViewVisibility(R.id.w_left, View.VISIBLE)
                    } else v.setViewVisibility(R.id.w_left, View.GONE)
                    for (i in 0 until minOf(6, t.length())) {
                        val x = t.getJSONObject(i)
                        val hl = i == next || (next < 0 && i == 0)
                        v.setTextViewText(names[i], x.getString("n"))
                        // أمر المالك (١٥ ديسمبر ٦:١٣ م): «اريد ارقام المواقيت كبيرة»؛ فيُكتب الوقت بلا «ص/م» ليتسع للخط الكبير
                        v.setTextViewText(times[i], x.getString("s").replace(" ص", "").replace(" م", "").replace(" AM", "").replace(" PM", ""))
                        v.setInt(cells[i], "setBackgroundResource", if (hl) R.drawable.widget_cell_next else R.drawable.widget_cell)
                        val col = if (hl) Color.parseColor("#4E2C0E") else if (x.optString("k") == "sunrise") Color.parseColor("#E2C072") else Color.WHITE
                        v.setTextColor(names[i], col)
                        v.setTextColor(times[i], col)
                    }
                    // تحديث عند الصلاة القادمة، وعند منتصف الليل
                    val cal = java.util.Calendar.getInstance()
                    cal.timeInMillis = now; cal.add(java.util.Calendar.DAY_OF_YEAR, 1)
                    cal.set(java.util.Calendar.HOUR_OF_DAY, 0); cal.set(java.util.Calendar.MINUTE, 0); cal.set(java.util.Calendar.SECOND, 30)
                    // التحديث القادم: أول الدقيقة التالية (لا يوقظ الهاتف؛ يصل حين يُفتح)، أو الصلاة، أو منتصف الليل
                    val nextMinute = (now / 60_000L + 1) * 60_000L + 1_000L
                    tickAt(c, minOf(nextMinute, nextMs + 30_000L, cal.timeInMillis))
                }
            } catch (e: Exception) {
                v.setTextViewText(R.id.w_next, "افتح التطبيق لتحديث المواقيت")
            }
            if (compact) {
                v.setViewVisibility(R.id.w_greg, View.GONE)
                v.setViewVisibility(R.id.w_since, View.GONE)
            }
            return v
        }
    }

    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) = update(c, m, ids)

    // تكبير البطاقة أو تصغيرها على الشاشة يعيد بناءها بحسب ارتفاعها الجديد
    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, o: android.os.Bundle) = update(c, m, intArrayOf(id))

    override fun onReceive(c: Context, i: Intent) {
        super.onReceive(c, i)
        if (i.action == TICK || i.action == Intent.ACTION_TIME_CHANGED || i.action == Intent.ACTION_TIMEZONE_CHANGED || i.action == Intent.ACTION_DATE_CHANGED) refresh(c)
    }
}
