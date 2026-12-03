package com.minavi.life_pilot

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.Voice
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/** Uses installed embedded voices only; this channel has no cloud fallback. */
internal class OfflineTranslationSpeech(private val context: Context) {
    private val main = Handler(Looper.getMainLooper())
    private var engine: TextToSpeech? = null
    private var initialized = false
    private var closed = false
    private var activeOwner: String? = null
    private val pending = mutableListOf<MethodChannel.Result>()

    private fun installedVoices(): List<Voice> = if (!initialized || closed) {
        emptyList()
    } else {
        engine?.voices.orEmpty().filter {
            !it.isNetworkConnectionRequired &&
                TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED !in it.features.orEmpty() &&
                it.locale.language.isNotEmpty()
        }
    }

    private fun voiceLanguages() = installedVoices().map { it.locale.language }.distinct()

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (closed) {
            result.success(null)
            return
        }
        when (call.method) {
            "languages" -> {
                if (initialized) {
                    result.success(voiceLanguages())
                } else {
                    pending.add(result)
                    if (engine != null) return
                    try {
                        engine = TextToSpeech(context.applicationContext) { status ->
                            main.post {
                                if (closed) return@post
                                initialized = status == TextToSpeech.SUCCESS
                                val languages = voiceLanguages()
                                val waiting = pending.toList()
                                pending.clear()
                                waiting.forEach { it.success(languages) }
                                if (!initialized) {
                                    engine?.shutdown()
                                    engine = null
                                }
                            }
                        }
                    } catch (_: RuntimeException) {
                        val waiting = pending.toList()
                        pending.clear()
                        waiting.forEach { it.success(emptyList<String>()) }
                    }
                }
            }
            "speak" -> {
                val owner = call.argument<String>("owner")
                val text = call.argument<String>("text")?.trim()
                val tag = call.argument<String>("language")
                val tts = engine
                if (owner == null || text.isNullOrEmpty() || tag.isNullOrEmpty() || tts == null) {
                    result.success(false)
                    return
                }
                val locale = Locale.forLanguageTag(tag)
                val voice = installedVoices()
                    .filter { it.locale.language == locale.language }
                    .sortedWith(compareByDescending<Voice> { it.locale == locale }.thenBy { it.name })
                    .firstOrNull()
                val spoken = voice != null && tts.setVoice(voice) == TextToSpeech.SUCCESS &&
                    tts.voice?.name == voice.name &&
                    tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, owner) == TextToSpeech.SUCCESS
                if (spoken) activeOwner = owner
                result.success(spoken)
            }
            "stop" -> {
                if (activeOwner != null && activeOwner == call.argument<String>("owner")) {
                    engine?.stop()
                    activeOwner = null
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun close() {
        closed = true
        val waiting = pending.toList()
        pending.clear()
        waiting.forEach { it.success(emptyList<String>()) }
        engine?.stop()
        engine?.shutdown()
        engine = null
    }
}
