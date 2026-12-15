package app.readcon.reader

import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var tts: TextToSpeech? = null
    private var ttsReady = false
    private var ttsInitFailed = false
    private var awaitSpeakCompletion = false
    private var speechRate = 1.0f
    private var pendingSpeakResult: MethodChannel.Result? = null
    private var activeUtteranceId: String? = null
    private val pendingActions = mutableListOf<() -> Unit>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "app.readcon.reader/tts",
        ).setMethodCallHandler { call, result ->
            handleTtsCall(call, result)
        }
    }

    private fun handleTtsCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setSpeechRate" -> {
                val rate = (call.arguments as? Number)?.toFloat() ?: 0.5f
                speechRate = (rate * 2.0f).coerceIn(0.1f, 3.0f)
                if (ttsReady) {
                    tts?.setSpeechRate(speechRate)
                }
                result.success(1)
            }
            "awaitSpeakCompletion" -> {
                awaitSpeakCompletion = (call.arguments as? Boolean) ?: false
                result.success(1)
            }
            "speak" -> {
                val text = (call.arguments as? String).orEmpty()
                if (text.isEmpty()) {
                    result.success(1)
                    return
                }
                ensureTts { ok ->
                    if (!ok) {
                        result.error("tts_unavailable", "Mecanismo de voz indisponível.", null)
                        return@ensureTts
                    }
                    speakNow(text, result)
                }
            }
            "stop" -> {
                pendingActions.clear()
                activeUtteranceId = null
                completePendingSpeak(0)
                if (ttsReady) {
                    tts?.stop()
                }
                result.success(1)
            }
            else -> result.notImplemented()
        }
    }

    private fun ensureTts(onReady: (Boolean) -> Unit) {
        if (ttsReady) {
            onReady(true)
            return
        }
        if (ttsInitFailed) {
            tts = null
            ttsInitFailed = false
        }
        pendingActions.add { onReady(ttsReady) }
        if (tts != null) return

        tts = TextToSpeech(applicationContext) { status ->
            mainHandler.post {
                if (status == TextToSpeech.SUCCESS) {
                    ttsReady = true
                    ttsInitFailed = false
                    tts?.setSpeechRate(speechRate)
                    tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                        override fun onStart(utteranceId: String?) {}

                        override fun onDone(utteranceId: String?) {
                            mainHandler.post {
                                if (utteranceId == activeUtteranceId) {
                                    activeUtteranceId = null
                                    completePendingSpeak(1)
                                }
                            }
                        }

                        override fun onStop(utteranceId: String?, interrupted: Boolean) {
                            mainHandler.post {
                                if (utteranceId == activeUtteranceId) {
                                    activeUtteranceId = null
                                    completePendingSpeak(0)
                                }
                            }
                        }

                        @Deprecated("Deprecated in Java")
                        override fun onError(utteranceId: String?) {
                            mainHandler.post {
                                if (utteranceId == activeUtteranceId) {
                                    activeUtteranceId = null
                                    completePendingSpeak(0)
                                }
                            }
                        }

                        override fun onError(utteranceId: String?, errorCode: Int) {
                            mainHandler.post {
                                if (utteranceId == activeUtteranceId) {
                                    activeUtteranceId = null
                                    completePendingSpeak(0)
                                }
                            }
                        }
                    })
                } else {
                    ttsReady = false
                    ttsInitFailed = true
                }
                val actions = pendingActions.toList()
                pendingActions.clear()
                actions.forEach { it() }
            }
        }
    }

    private fun speakNow(text: String, result: MethodChannel.Result) {
        val engine = tts
        if (engine == null || !ttsReady) {
            result.error("tts_unavailable", "Mecanismo de voz indisponível.", null)
            return
        }
        completePendingSpeak(0)
        engine.setSpeechRate(speechRate)
        val utteranceId = UUID.randomUUID().toString()
        val params = Bundle().apply {
            putString(TextToSpeech.Engine.KEY_PARAM_UTTERANCE_ID, utteranceId)
        }
        val status = engine.speak(text, TextToSpeech.QUEUE_FLUSH, params, utteranceId)
        if (status != TextToSpeech.SUCCESS) {
            result.error("tts_speak_failed", "Falha ao reproduzir texto.", null)
            return
        }
        if (awaitSpeakCompletion) {
            activeUtteranceId = utteranceId
            pendingSpeakResult = result
        } else {
            result.success(1)
        }
    }

    private fun completePendingSpeak(value: Int) {
        val pending = pendingSpeakResult ?: return
        pendingSpeakResult = null
        pending.success(value)
    }

    override fun onDestroy() {
        pendingActions.clear()
        activeUtteranceId = null
        completePendingSpeak(0)
        tts?.stop()
        tts?.shutdown()
        tts = null
        ttsReady = false
        super.onDestroy()
    }
}
