package org.waqf.sharia_fi_hayatik

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import io.flutter.plugin.common.MethodChannel

/**
 * التعرّف على التلاوة بخدمة الكلام في الهاتف (أمر المالك ٢٤ ديسمبر ٢٠٢٦: «نفذ كل الخصائص الموجود كلها في ترتيل»).
 * يستمع بالعربية ويرسل الكلام أولاً بأول إلى التطبيق؛ ويعيد الاستماع تلقائياً حين يتوقف القارئ لحظة،
 * حتى يُوقفه التطبيق. لا يُحفظ الصوت ولا يُرسل لغير خدمة الكلام في الهاتف.
 */
object VoiceListener {
    private var sr: SpeechRecognizer? = null
    private var on = false
    private var ch: MethodChannel? = null
    private var act: Activity? = null

    fun available(a: Activity): Boolean = SpeechRecognizer.isRecognitionAvailable(a)

    private fun send(text: String, fin: Boolean) {
        act?.runOnUiThread { try { ch?.invokeMethod("speech", mapOf("text" to text, "final" to fin)) } catch (e: Exception) {} }
    }

    private fun sendState(s: String) {
        act?.runOnUiThread { try { ch?.invokeMethod("speechState", mapOf("state" to s)) } catch (e: Exception) {} }
    }

    private fun intent(): Intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
        putExtra(RecognizerIntent.EXTRA_LANGUAGE, "ar-SA")
        putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, "ar-SA")
        putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
        putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        // مهلة أطول للسكتات بين الآيات
        putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_COMPLETE_SILENCE_LENGTH_MILLIS, 4000L)
        putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_POSSIBLY_COMPLETE_SILENCE_LENGTH_MILLIS, 4000L)
        putExtra(RecognizerIntent.EXTRA_SPEECH_INPUT_MINIMUM_LENGTH_MILLIS, 15000L)
    }

    fun start(a: Activity, channel: MethodChannel): Boolean {
        act = a; ch = channel
        if (!SpeechRecognizer.isRecognitionAvailable(a)) return false
        on = true
        a.runOnUiThread { listen() }
        return true
    }

    private fun listen() {
        val a = act ?: return
        if (!on) return
        try { sr?.destroy() } catch (e: Exception) {}
        sr = SpeechRecognizer.createSpeechRecognizer(a).apply {
            setRecognitionListener(object : RecognitionListener {
                override fun onReadyForSpeech(params: Bundle?) = sendState("ready")
                override fun onBeginningOfSpeech() = sendState("speaking")
                override fun onRmsChanged(rmsdB: Float) {}
                override fun onBufferReceived(buffer: ByteArray?) {}
                override fun onEndOfSpeech() {}
                override fun onError(error: Int) {
                    // ٧ لا كلام، ٦ انتهت المهلة: نعيد الاستماع. ٩ لا إذن. ٢ أو ١ لا إنترنت.
                    when (error) {
                        SpeechRecognizer.ERROR_INSUFFICIENT_PERMISSIONS -> { on = false; sendState("noperm") }
                        SpeechRecognizer.ERROR_NETWORK, SpeechRecognizer.ERROR_NETWORK_TIMEOUT -> { on = false; sendState("nonet") }
                        else -> if (on) a.window.decorView.postDelayed({ listen() }, 250) else sendState("stopped")
                    }
                }
                override fun onResults(results: Bundle?) {
                    val t = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull() ?: ""
                    if (t.isNotBlank()) send(t, true)
                    if (on) a.window.decorView.postDelayed({ listen() }, 150) else sendState("stopped")
                }
                override fun onPartialResults(partial: Bundle?) {
                    val t = partial?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull() ?: ""
                    if (t.isNotBlank()) send(t, false)
                }
                override fun onEvent(eventType: Int, params: Bundle?) {}
            })
            startListening(intent())
        }
    }

    fun stop() {
        on = false
        act?.runOnUiThread {
            try { sr?.stopListening(); sr?.destroy() } catch (e: Exception) {}
            sr = null
            sendState("stopped")
        }
    }
}
