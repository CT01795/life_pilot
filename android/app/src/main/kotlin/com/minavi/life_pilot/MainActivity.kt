package com.minavi.life_pilot

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var offlineSpeech: OfflineTranslationSpeech? = null
    private var offlineSpeechChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val speech = OfflineTranslationSpeech(applicationContext)
        offlineSpeech = speech
        offlineSpeechChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "life_pilot/offline_translation_speech"
        ).also { it.setMethodCallHandler(speech::handle) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        offlineSpeechChannel?.setMethodCallHandler(null)
        offlineSpeechChannel = null
        offlineSpeech?.close()
        offlineSpeech = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
