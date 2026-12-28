package org.waqf.sharia_fi_hayatik

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** قناة بين التطبيق وأندرويد: الصامت بعد الأذان، ومصغّرة مواقيت الصلاة، وتثبيت التحديث. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.waqf/native")
        // زر «إيقاف التلاوة» في الإشعار يوقف مشغّل التطبيق
        RecitationKeeper.onStop = { runOnUiThread { try { ch.invokeMethod("recitationStop", null) } catch (e: Exception) {} } }
        ch.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "recitationKeep" -> {
                        if (call.argument<Boolean>("on") == true) RecitationKeeper.start(this, call.argument<String>("title") ?: "")
                        else RecitationKeeper.stop(this)
                        result.success(true)
                    }
                    "hasDnd" -> result.success(SilentReceiver.hasAccess(this))
                    "openDnd" -> {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                        result.success(true)
                    }
                    "silentSchedule" -> {
                        val raw = call.argument<List<List<Number>>>("slots") ?: emptyList()
                        result.success(SilentReceiver.schedule(this, raw.map { Pair(it[0].toLong(), it[1].toLong()) }))
                    }
                    "silentNow" -> {
                        val min = call.argument<Int>("minutes") ?: 1
                        result.success(SilentReceiver.applyNow(this, System.currentTimeMillis() + min * 60_000L))
                    }
                    "adhanSchedule" -> result.success(AdhanPlayer.schedule(this, call.argument<String>("jobs") ?: "[]"))
                    "adhanNow" -> {
                        val job = call.argument<String>("job") ?: "{}"
                        val sec = call.argument<Int>("seconds") ?: 0
                        if (sec <= 0) AdhanPlayer.start(this, job) else AdhanPlayer.later(this, job, System.currentTimeMillis() + sec * 1000L)
                        result.success(true)
                    }
                    "adhanCount" -> result.success(AdhanPlayer.count(this))
                    // صوت التنبيهات المنطوقة (أمر المالك ٢٧ ديسمبر ١٢:٠٢ م: «اريد في التنبيهات صوت رجل»)
                    "ttsVoices" -> withTts { t ->
                        if (t == null) result.success(listOf(mapOf("saved" to AdhanVoice.saved(this))))
                        else result.success(AdhanVoice.arabic(t).map { mapOf("name" to it.name, "male" to AdhanVoice.isMale(it), "net" to it.isNetworkConnectionRequired) } + listOf(mapOf("saved" to AdhanVoice.saved(this))))
                        false
                    }
                    "ttsSetVoice" -> { AdhanVoice.save(this, call.argument<String>("name") ?: ""); result.success(true) }
                    "ttsTry" -> {
                        val name = call.argument<String>("name") ?: ""
                        val text = call.argument<String>("text") ?: "الآن حان وقت صلاة الظهر"
                        withTts { t ->
                            if (t == null) { result.success(false); false } else {
                                AdhanVoice.apply(this, t, name)
                                t.setSpeechRate(0.9f)
                                t.speak(text, android.speech.tts.TextToSpeech.QUEUE_FLUSH, null, "try")
                                result.success(true)
                                true
                            }
                        }
                    }
                    "adhanStop" -> { AdhanPlayer.stop(this); result.success(true) }
                    "ringerMode" -> result.success(SilentReceiver.ringerMode(this))
                    "widgetData" -> {
                        PrayerWidget.save(this, call.argument<String>("json") ?: "{}")
                        result.success(PrayerWidget.count(this))
                    }
                    "widgetCount" -> result.success(PrayerWidget.count(this))
                    "canInstall" -> result.success(ApkInstaller.canInstall(this))
                    "installPermission" -> { ApkInstaller.openPermission(this); result.success(true) }
                    "installApk" -> result.success(ApkInstaller.install(this, call.argument<String>("path") ?: ""))
                    "keepScreenOn" -> {
                        if (call.argument<Boolean>("on") == true) window.addFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        else window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(true)
                    }
                    // «تحميل المصحف PDF» (أمر المالك ١٩ ديسمبر)
                    "pdfSave" -> result.success(PdfSaver.save(this, call.argument<String>("path") ?: "", call.argument<String>("name") ?: "mushaf.pdf"))
                    "pdfOpen" -> result.success(PdfSaver.open(this, call.argument<String>("uri") ?: ""))
                    "imageSave" -> result.success(ImageSaver.save(this, call.argument<String>("path") ?: "", call.argument<String>("name") ?: "card.png"))
                    "imageShare" -> result.success(ImageSaver.share(this, call.argument<String>("uri") ?: ""))
                    "pdfShare" -> result.success(PdfSaver.share(this, call.argument<String>("uri") ?: ""))
                    "shareText" -> {
                        val send = android.content.Intent(android.content.Intent.ACTION_SEND).setType("text/plain")
                            .putExtra(android.content.Intent.EXTRA_TEXT, call.argument<String>("text") ?: "")
                        startActivity(android.content.Intent.createChooser(send, null))
                        result.success(true)
                    }
                    // «سمّعني وصحّح لي» و«ابحث بصوتك» (خصائص ترتيل، أمر المالك ٢٤ ديسمبر)
                    "micPerm" -> {
                        if (checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) == android.content.pm.PackageManager.PERMISSION_GRANTED) result.success(true)
                        else { micResult = result; requestPermissions(arrayOf(android.Manifest.permission.RECORD_AUDIO), 7301) }
                    }
                    "speechStart" -> result.success(VoiceListener.start(this, ch))
                    "speechStop" -> { VoiceListener.stop(); result.success(true) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("native", e.message, null)
            }
        }
    }

    private var tryTts: android.speech.tts.TextToSpeech? = null

    /** يجهّز محرك الكلام بالعربية ثم ينفّذ [f] (بـ null إن تعذّر)؛ إن أعادت false يُغلق المحرك. */
    private fun withTts(f: (android.speech.tts.TextToSpeech?) -> Boolean) {
        try { tryTts?.stop(); tryTts?.shutdown() } catch (e: Exception) {}
        var t: android.speech.tts.TextToSpeech? = null
        t = android.speech.tts.TextToSpeech(this, { st ->
            runOnUiThread {
                val e = t
                if (st != android.speech.tts.TextToSpeech.SUCCESS || e == null) { f(null); return@runOnUiThread }
                e.setLanguage(java.util.Locale("ar"))
                if (!f(e)) { try { e.shutdown() } catch (x: Exception) {} } else tryTts = e
            }
        }, AdhanVoice.engine(this))
    }

    private var micResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 7301) {
            micResult?.success(grantResults.isNotEmpty() && grantResults[0] == android.content.pm.PackageManager.PERMISSION_GRANTED)
            micResult = null
        }
    }

    override fun onDestroy() {
        VoiceListener.stop()
        // إن أُغلق التطبيق نهائياً توقفت التلاوة، فلا يبقى إشعارها
        RecitationKeeper.onStop = null
        RecitationKeeper.stop(this)
        super.onDestroy()
    }
}
