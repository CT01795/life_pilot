package com.minavi.life_pilot

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var offlineSpeech: OfflineTranslationSpeech? = null
    private var offlineSpeechChannel: MethodChannel? = null
    private var recoveryChannel: MethodChannel? = null
    private var recovery: FamilyRecoveryDevice? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val speech = OfflineTranslationSpeech(applicationContext)
        offlineSpeech = speech
        offlineSpeechChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "life_pilot/offline_translation_speech"
        ).also { it.setMethodCallHandler(speech::handle) }
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            val device = FamilyRecoveryDevice(this)
            recovery = device
            recoveryChannel = MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, "life_pilot/family_recovery"
            ).also { it.setMethodCallHandler(device::handle) }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        recoveryChannel?.setMethodCallHandler(null)
        recoveryChannel = null
        recovery?.close()
        recovery = null
        offlineSpeechChannel?.setMethodCallHandler(null)
        offlineSpeechChannel = null
        offlineSpeech?.close()
        offlineSpeech = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
