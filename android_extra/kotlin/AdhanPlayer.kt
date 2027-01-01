package org.waqf.sharia_fi_hayatik

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.VibrationEffect
import android.os.Vibrator
import org.json.JSONArray
import org.json.JSONObject

/**
 * مشغّل الأذان (أمر المالك ١٦ ديسمبر ٥:٣٨ م: «عندما اريد رفع صوت الاذان يفصل الاذان»).
 * كان الأذان صوتَ إشعار، وأندرويد يوقف صوت الإشعار عند الضغط على زر الصوت.
 * صار الأذان يُشغَّل بمشغّل صوت في خدمة أمامية: زرّا الصوت يرفعانه ويخفضانه ولا يوقفانه،
 * ويوقفه زر «إيقاف الأذان» في الإشعار أو سحب الإشعار.
 */
object AdhanPlayer {
    const val PLAY = "org.waqf.sharia_fi_hayatik.ADHAN_PLAY"
    const val STOP = "org.waqf.sharia_fi_hayatik.ADHAN_STOP"
    private const val PREFS = "waqf_adhan"
    private const val MAX = 120
    const val CH = "adhan_play_v1"

    private fun pi(c: Context, i: Int, extras: JSONObject?): PendingIntent {
        val it = Intent(c, AdhanReceiver::class.java).setAction(PLAY)
        if (extras != null) it.putExtra("job", extras.toString())
        return PendingIntent.getBroadcast(c, 8300 + i, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun set(am: AlarmManager, at: Long, p: PendingIntent) {
        if (Build.VERSION.SDK_INT >= 31 && !am.canScheduleExactAlarms()) am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, p)
        else if (Build.VERSION.SDK_INT >= 23) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, p)
        else am.setExact(AlarmManager.RTC_WAKEUP, at, p)
    }

    /** يرتّب الأذانات [{at, sound, title, body, alarm, vib}] ويحفظها لإعادتها بعد إعادة تشغيل الهاتف. */
    fun schedule(c: Context, jobs: String): Int {
        c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("jobs", jobs).apply()
        return arm(c, jobs)
    }

    fun arm(c: Context, jobs: String?): Int {
        val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until MAX) am.cancel(pi(c, i, null))
        val arr = try { JSONArray(jobs ?: "[]") } catch (e: Exception) { JSONArray() }
        val now = System.currentTimeMillis()
        var n = 0
        // بلاغ المالك (٣١ ديسمبر ٧:٠٢ م): «تنبيهات المسبحة غير دقيقة» — كانت أول ١٢٠ مهمة في القائمة (ومنها ما مضى) تحجز الخانات،
        // فلا يُرتَّب ما بعدها حتى يُفتح التطبيق. الآن تُرتَّب أقرب ١٢٠ مهمة قادمة، ويُعاد الترتيب بعد كل تنبيه (نافذة متدحرجة).
        for (i in 0 until arr.length()) {
            if (n >= MAX) break
            val j = arr.getJSONObject(i)
            val at = j.getLong("at")
            if (at <= now) continue
            set(am, at, pi(c, n, j))
            n++
        }
        return n
    }

    /** تجربة بعد مدة، لا تمسّ الأذانات المرتَّبة. */
    fun later(c: Context, job: String, at: Long) {
        set(c.getSystemService(Context.ALARM_SERVICE) as AlarmManager, at, pi(c, MAX, JSONObject(job)))
    }

    /** عدد الأذانات المرتَّبة القادمة. */
    fun count(c: Context): Int {
        val arr = try { JSONArray(c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("jobs", "[]")) } catch (e: Exception) { JSONArray() }
        val now = System.currentTimeMillis()
        var n = 0
        for (i in 0 until arr.length()) { val o = arr.getJSONObject(i); if (o.optLong("at", 0) > now && o.optString("sound", "").isNotEmpty() && !o.optBoolean("quiet", false)) n++ } // الأذانات وحدها، لا التنبيهات المنطوقة
        return n
    }

    fun rearm(c: Context) = arm(c, c.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("jobs", "[]"))

    fun start(c: Context, job: String) {
        val it = Intent(c, AdhanService::class.java).setAction(PLAY).putExtra("job", job)
        try {
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(it) else c.startService(it)
        } catch (e: Exception) {
            fallback(c, JSONObject(job))
        }
    }

    fun stop(c: Context) {
        c.stopService(Intent(c, AdhanService::class.java))
    }

    fun channel(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CH) != null) return
        val ch = NotificationChannel(CH, "الأذان", NotificationManager.IMPORTANCE_HIGH)
        ch.description = "إشعار الأذان وزر إيقافه (الصوت من مشغّل الأذان)"
        ch.setSound(null, null)
        ch.enableVibration(false)
        nm.createNotificationChannel(ch)
    }

    fun notification(c: Context, j: JSONObject, playing: Boolean): Notification {
        channel(c)
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, CH) else Notification.Builder(c)
        val open = c.packageManager.getLaunchIntentForPackage(c.packageName)
        b.setSmallIcon(c.applicationInfo.icon)
            .setContentTitle(j.optString("title", "الأذان"))
            .setContentText(j.optString("body", ""))
            .setCategory(Notification.CATEGORY_ALARM)
            .setShowWhen(true)
            .setAutoCancel(true)
        if (open != null) b.setContentIntent(PendingIntent.getActivity(c, 8390, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
        if (playing) {
            val stopPi = PendingIntent.getBroadcast(c, 8391, Intent(c, AdhanReceiver::class.java).setAction(STOP), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            b.setDeleteIntent(stopPi)
            @Suppress("DEPRECATION")
            b.addAction(0, "إيقاف الأذان", stopPi)
        }
        if (Build.VERSION.SDK_INT < 26) @Suppress("DEPRECATION") b.setPriority(Notification.PRIORITY_MAX)
        return b.build()
    }

    /** إن تعذّر تشغيل الخدمة: إشعار عادي على الأقل. */
    fun fallback(c: Context, j: JSONObject) {
        try {
            (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).notify(8392, notification(c, j, false))
        } catch (e: Exception) {
        }
    }
}

class AdhanReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        try {
            when (i.action) {
                AdhanPlayer.PLAY -> { AdhanPlayer.start(c, i.getStringExtra("job") ?: "{}"); AdhanPlayer.rearm(c) }
                AdhanPlayer.STOP -> AdhanPlayer.stop(c)
                Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED, "android.intent.action.QUICKBOOT_POWERON" -> AdhanPlayer.rearm(c)
            }
        } catch (e: Exception) {
        }
    }
}

class AdhanService : Service() {
    private var mp: MediaPlayer? = null
    private var am: AudioManager? = null
    private var stream = -1
    private var oldVol = -1

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, flags: Int, startId: Int): Int {
        val j = try { JSONObject(i?.getStringExtra("job") ?: "{}") } catch (e: Exception) { JSONObject() }
        // طلب الشيخ وحيد (٢٥ ديسمبر ٨:٢٨ ص): التنبيه يُقال بالصوت «الآن حان وقت…». تنبيه الكلام وحده (بلا أذان)
        // له إشعاره من التطبيق، فيُزال إشعار هذه الخدمة بعد الكلام.
        // أمر المالك (٣١ ديسمبر): لا نداء آلياً أبداً — حتى المواعيد المحفوظة من إصدارات سابقة لا تُنطق
        val say = ""
        // تسجيلات الشيخ وحيد بصوته (١ يناير ٢٠٢٧): «الآن حان وقت صلاة …» و«بقي ربع ساعة على …» والأذكار —
        // تُسمع قبل الأذان أو الرنّة إن وُجد التسجيل، ولا ناطق آلي أبداً
        val clipName = j.optString("clip", "")
        val clipRes = if (clipName.isEmpty()) 0 else resources.getIdentifier(clipName, "raw", packageName)
        quiet = j.optBoolean("quiet", false)
        val n = AdhanPlayer.notification(this, j, true)
        if (Build.VERSION.SDK_INT >= 29) startForeground(8393, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK) else startForeground(8393, n)
        release()
        val alarm = j.optBoolean("alarm", true)
        val a = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        am = a
        // «الأذان يتبع الصامت»: إن كان الهاتف صامتاً أو على الاهتزاز فلا صوت
        val mute = !alarm && a.ringerMode != AudioManager.RINGER_MODE_NORMAL
        if (j.optBoolean("vib", false)) vibrate()
        val snd = j.optString("sound", "")
        val res = if (snd.isEmpty()) 0 else resources.getIdentifier(snd, "raw", packageName)
        if (mute || (res == 0 && clipRes == 0)) {
            finish()
            return START_NOT_STICKY
        }
        val attrs = AudioAttributes.Builder()
            .setUsage(if (alarm) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION_EVENT)
            .setContentType(if (res == 0) AudioAttributes.CONTENT_TYPE_SPEECH else AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        // مستوى صوت الأذان من التطبيق (أمر المالك ١٧ ديسمبر ٧:٣٩ ص: «الصوت منخفض جداً»):
        // يُرفع صوت المنبّه (أو الإشعارات) إلى المستوى المختار أثناء الأذان، ثم يعود كما كان
        val level = j.optInt("level", 100)
        if (level > 0) {
            try {
                stream = if (alarm) AudioManager.STREAM_ALARM else AudioManager.STREAM_NOTIFICATION
                oldVol = a.getStreamVolume(stream)
                val max = a.getStreamMaxVolume(stream)
                a.setStreamVolume(stream, maxOf(1, Math.round(max * level / 100f)), 0)
            } catch (e: Exception) {
                stream = -1
            }
        }
        if (Build.VERSION.SDK_INT >= 26) {
            try { a.requestAudioFocus(android.media.AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK).setAudioAttributes(attrs).build()) } catch (e: Exception) {}
        }
        // أمر المالك (٢٨ ديسمبر ٨:٠٩ م): «عند قلب او تحريك الهاتف يتوقف الاذان»، وإضاءة الشاشة أثناء الأذان
        if (res != 0) watch(j.optBoolean("flip", true), j.optBoolean("shake", true), j.optBoolean("wake", false))
        if (clipRes != 0) playClip(clipRes, attrs) { if (res != 0) play(res, attrs) else finish() } else play(res, attrs)
        return START_NOT_STICKY
    }

    private var quiet = false

    // ===== إيقاف الأذان بقلب الهاتف أو تحريكه، وإضاءة الشاشة =====
    private var sm: android.hardware.SensorManager? = null
    private var sl: android.hardware.SensorEventListener? = null
    private var wl: android.os.PowerManager.WakeLock? = null
    private var offRx: BroadcastReceiver? = null

    private fun stopNow() {
        android.os.Handler(android.os.Looper.getMainLooper()).post { finish() }
    }

    private fun watch(flip: Boolean, shake: Boolean, wake: Boolean) {
        val t0 = System.currentTimeMillis()
        if (flip || shake) {
            try {
                val m = getSystemService(Context.SENSOR_SERVICE) as android.hardware.SensorManager
                val acc = m.getDefaultSensor(android.hardware.Sensor.TYPE_ACCELEROMETER)
                if (acc != null) {
                    var sawUp = false
                    var downN = 0
                    var last = -1f
                    var hits = 0
                    var hitAt = 0L
                    val l = object : android.hardware.SensorEventListener {
                        override fun onSensorChanged(e: android.hardware.SensorEvent) {
                            val now = System.currentTimeMillis()
                            if (now - t0 < 1500) return // ثانية ونصف أولاً حتى يستقر القياس
                            val x = e.values[0]; val y = e.values[1]; val z = e.values[2]
                            if (flip) {
                                // قلب: كان وجه الهاتف إلى أعلى، ثم صار إلى أسفل
                                if (z > 4f) sawUp = true
                                if (sawUp && z < -7f) { downN++; if (downN >= 3) { stopNow(); return } } else downN = 0
                            }
                            if (shake) {
                                // تحريك أو هزّ: تغيّر قوي في التسارع مرتين خلال ثانية
                                val g = Math.sqrt((x * x + y * y + z * z).toDouble()).toFloat()
                                if (last >= 0 && Math.abs(g - last) > 6f) {
                                    if (now - hitAt > 1000) hits = 0
                                    hits++; hitAt = now
                                    if (hits >= 2) { stopNow(); return }
                                }
                                last = g
                            }
                        }
                        override fun onAccuracyChanged(s: android.hardware.Sensor?, a: Int) {}
                    }
                    m.registerListener(l, acc, android.hardware.SensorManager.SENSOR_DELAY_UI)
                    sm = m; sl = l
                }
            } catch (e: Exception) {}
        }
        if (wake) {
            try {
                val pm = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
                @Suppress("DEPRECATION")
                val w = pm.newWakeLock(android.os.PowerManager.SCREEN_BRIGHT_WAKE_LOCK or android.os.PowerManager.ACQUIRE_CAUSES_WAKEUP, "waqf:adhan")
                w.acquire(10 * 60 * 1000L)
                wl = w
                // الضغط على زر الطاقة يطفئ الشاشة فيتوقف الأذان
                val r = object : BroadcastReceiver() {
                    override fun onReceive(c: Context, i: Intent) { if (System.currentTimeMillis() - t0 > 1500) stopNow() }
                }
                registerReceiver(r, android.content.IntentFilter(Intent.ACTION_SCREEN_OFF))
                offRx = r
            } catch (e: Exception) {}
        }
    }

    private fun unwatch() {
        try { sl?.let { sm?.unregisterListener(it) } } catch (e: Exception) {}
        sl = null; sm = null
        try { if (wl?.isHeld == true) wl?.release() } catch (e: Exception) {}
        wl = null
        try { offRx?.let { unregisterReceiver(it) } } catch (e: Exception) {}
        offRx = null
    }
    private var tts: android.speech.tts.TextToSpeech? = null

    /** يقول [text] بالعربية بمحرك الكلام في الهاتف، ثم ينفّذ [then] (ولو تعذّر الكلام). */
    /** اسم الملف المسجَّل لعبارة منطوقة: say_ وأول ١٢ حرفاً من بصمة MD5 للنص (يطابق tools/make_voices.py) */
    private fun clipFor(text: String): Int = try {
        val md = java.security.MessageDigest.getInstance("MD5").digest(text.toByteArray(Charsets.UTF_8))
        val hex = md.joinToString("") { "%02x".format(it) }
        resources.getIdentifier("say_" + hex.substring(0, 12), "raw", packageName)
    } catch (e: Exception) { 0 }

    /** تشغيل تسجيل قصير بصوت الشيخ ثم متابعة ما بعده */
    private fun playClip(clip: Int, attrs: AudioAttributes, then: () -> Unit) {
        try {
            val fd = resources.openRawResourceFd(clip)
            val p = MediaPlayer()
            p.setAudioAttributes(attrs)
            p.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
            fd.close()
            var done = false
            val fin = { if (!done) { done = true; try { p.release() } catch (e: Exception) {}; if (mp === p) mp = null; then() } }
            p.setOnCompletionListener { fin() }
            p.setOnErrorListener { _, _, _ -> fin(); true }
            p.prepare()
            p.start()
            mp = p
        } catch (e: Exception) { then() }
    }

    private fun speak(text: String, attrs: AudioAttributes, then: () -> Unit) {
        // أمر المالك (٣١ ديسمبر ٨:٤٤ ص): «اريد صوت رجل قراءة عربية فصحى» — العبارات الثابتة مسجّلة سلفاً بصوت رجل فصيح،
        // فلا تتوقف على محرك الكلام في الهاتف (كان ينطقها بلهجة)؛ وما لم يُسجَّل (أذكار يضيفها المستخدم) يبقى بمحرك الكلام.
        val clip = clipFor(text)
        if (clip != 0) {
            try {
                val fd = resources.openRawResourceFd(clip)
                val p = MediaPlayer()
                p.setAudioAttributes(attrs)
                p.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                fd.close()
                var done = false
                val fin = { if (!done) { done = true; try { p.release() } catch (e: Exception) {}; if (mp === p) mp = null; then() } }
                p.setOnCompletionListener { fin() }
                p.setOnErrorListener { _, _, _ -> fin(); true }
                p.prepare()
                p.start()
                mp = p
                return
            } catch (e: Exception) {}
        }
        val h = android.os.Handler(android.os.Looper.getMainLooper())
        var done = false
        val fin = { h.post { if (!done) { done = true; then() } } }
        try {
            tts = android.speech.tts.TextToSpeech(this, { st ->
                val t = tts
                if (st != android.speech.tts.TextToSpeech.SUCCESS || t == null) { fin(); return@TextToSpeech }
                val r = t.setLanguage(java.util.Locale("ar"))
                if (r == android.speech.tts.TextToSpeech.LANG_MISSING_DATA || r == android.speech.tts.TextToSpeech.LANG_NOT_SUPPORTED) { fin(); return@TextToSpeech }
                t.setAudioAttributes(attrs)
                // أمر المالك (٢٧ ديسمبر ١٢:٠٢ م): «اريد في التنبيهات صوت رجل»
                AdhanVoice.apply(this, t)
                t.setSpeechRate(0.9f)
                t.setOnUtteranceProgressListener(object : android.speech.tts.UtteranceProgressListener() {
                    override fun onStart(id: String?) {}
                    override fun onDone(id: String?) { fin() }
                    @Deprecated("Deprecated in Java")
                    override fun onError(id: String?) { fin() }
                })
                t.speak(text, android.speech.tts.TextToSpeech.QUEUE_FLUSH, null, "say")
            }, AdhanVoice.engine(this))
        } catch (e: Exception) {
            fin()
        }
        // إن لم يُكمل محرك الكلام خلال ٢٠ ثانية نكمل
        h.postDelayed({ fin() }, 20000)
    }

    private fun play(res: Int, attrs: AudioAttributes) {
        try {
            val fd = resources.openRawResourceFd(res)
            val p = MediaPlayer()
            p.setAudioAttributes(attrs)
            p.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
            fd.close()
            p.setOnCompletionListener { finish() }
            p.setOnErrorListener { _, _, _ -> finish(); true }
            p.prepare()
            p.start()
            mp = p
        } catch (e: Exception) {
            finish()
        }
    }

    private fun vibrate() {
        try {
            val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            val pattern = longArrayOf(0, 600, 400, 600, 400, 600)
            if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createWaveform(pattern, -1)) else @Suppress("DEPRECATION") v.vibrate(pattern, -1)
        } catch (e: Exception) {
        }
    }

    /** انتهى الأذان: يبقى الإشعار (بلا زر الإيقاف) ويتوقف المشغّل. */
    private fun finish() {
        release()
        if (Build.VERSION.SDK_INT >= 24) stopForeground(if (quiet) Service.STOP_FOREGROUND_REMOVE else Service.STOP_FOREGROUND_DETACH) else @Suppress("DEPRECATION") stopForeground(quiet)
        stopSelf()
    }

    private fun release() {
        unwatch()
        try {
            mp?.stop()
        } catch (e: Exception) {
        }
        mp?.release()
        mp = null
        try { tts?.stop(); tts?.shutdown() } catch (e: Exception) {}
        tts = null
        // يعود صوت الهاتف كما كان قبل الأذان
        if (stream >= 0 && oldVol >= 0) {
            try {
                am?.setStreamVolume(stream, oldVol, 0)
            } catch (e: Exception) {
            }
        }
        stream = -1
        oldVol = -1
    }

    override fun onDestroy() {
        release()
        super.onDestroy()
    }
}


/** اختيار صوت التنبيهات المنطوقة (أمر المالك ٢٧ ديسمبر ١٢:٠٢ م: «اريد في التنبيهات صوت رجل»).
 *  محرك الكلام لا يذكر جنس الصوت، فنختار صوتاً رجالياً بأسمائه المعروفة، ويستطيع المستخدم أن يختار بنفسه بعد التجربة. */
object AdhanVoice {
    private const val PREFS = "waqf_adhan"
    // أصوات رجالية معروفة لمحرك جوجل وسامسونج بالعربية
    // ‏smtm/smtf: أسماء أصوات سامسونج للرجل والأنثى
    private val maleHints = listOf("-ard-", "-are-", "ar-xa-x-ard", "ar-xa-x-are", "#male", "_male", "-male", "male", "smtm")

    fun saved(c: android.content.Context): String = c.getSharedPreferences(PREFS, android.content.Context.MODE_PRIVATE).getString("voice", "") ?: ""
    fun save(c: android.content.Context, name: String) = c.getSharedPreferences(PREFS, android.content.Context.MODE_PRIVATE).edit().putString("voice", name).apply()

    fun arabic(t: android.speech.tts.TextToSpeech): List<android.speech.tts.Voice> = try {
        (t.voices ?: emptySet()).filter { it.locale.language == "ar" && !it.features.contains(android.speech.tts.TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED) }
            .sortedWith(compareBy({ it.isNetworkConnectionRequired }, { it.name }))
    } catch (e: Exception) { emptyList() }

    // أمر المالك (٢٨ ديسمبر ٥:٢٣ م): «صوت رجل يتكلم باللغة العربية الفصحى» — محرّك جوجل للنطق أولاً،
    // وأصواته العربية (ar-xa) فصحى، والرجالية منها ard وare.
    const val GOOGLE = "com.google.android.tts"
    fun engine(c: android.content.Context): String? = try {
        c.packageManager.getPackageInfo(GOOGLE, 0); GOOGLE
    } catch (e: Exception) { null }

    /** ترتيب الأفضلية: صوت جوجل الرجالي الفصيح المحمّل في الهاتف، ثم الذي يحتاج الإنترنت، ثم غيره */
    private fun rank(v: android.speech.tts.Voice): Int {
        val n = v.name.lowercase()
        val g = if (n.contains("ar-xa-x-ard")) 0 else if (n.contains("ar-xa-x-are")) 1 else 5
        return g * 2 + (if (v.isNetworkConnectionRequired) 1 else 0)
    }

    fun isMale(v: android.speech.tts.Voice): Boolean {
        val n = v.name.lowercase()
        return !n.contains("female") && !n.contains("smtf") && maleHints.any { n.contains(it) }
    }

    /** الصوت المحفوظ، وإلا أول صوت رجالي معروف */
    fun apply(c: android.content.Context, t: android.speech.tts.TextToSpeech, name: String = saved(c)) {
        try {
            val l = arabic(t)
            // أمر المالك (٢٧ ديسمبر ١٢:٢٣ م): «عند التنبيه يوجد صوت انثى الغيه نهائيا» — لا يُستعمل إلا صوت رجل
            val males = l.filter { isMale(it) }
            val v = (if (name.isNotEmpty()) males.firstOrNull { it.name == name } else null) ?: males.minByOrNull { rank(it) }
            if (v != null) t.voice = v
            // إن لم يوجد في الهاتف صوت رجل: يُخفض صوت الهاتف كثيراً ليكون صوتاً رجالياً
            t.setPitch(if (v == null) 0.6f else 1.0f)
        } catch (e: Exception) {}
    }
}
