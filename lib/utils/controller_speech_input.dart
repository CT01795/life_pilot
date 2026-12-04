import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/service/service_speech.dart';
import 'package:life_pilot/utils/tts/native_speech.dart';

/// Shared form state. The service owns native speech operations; forms own
/// the destination field and must reject results after stopping or leaving.
class ControllerSpeechInput extends SafeChangeNotifier {
  ControllerSpeechInput({
    ServiceSpeech? serviceSpeech,
    bool offlineOnly = false,
    ServiceOfflineTranslationSpeech? offlineSpeech,
  }) : _speechService = offlineOnly ? null : serviceSpeech,
       _offlineSpeech = offlineOnly
           ? offlineSpeech ?? ServiceOfflineTranslationSpeech()
           : null {
    if (_offlineSpeech case final local?) {
      unawaited(
        local.initialize().then((_) {
          if (!notifierDisposed) notifyListeners();
        }),
      );
    }
  }

  ServiceSpeech? _speechService;
  final ServiceOfflineTranslationSpeech? _offlineSpeech;
  ServiceSpeech get _speech => _speechService ??= ServiceSpeech();
  int _speechRequest = 0;
  bool _isListening = false;
  String? _currentListeningKey;

  bool get isListening => _isListening;
  String? get currentListeningKey => _currentListeningKey;
  bool get canDictate => !notifierDisposed && _offlineSpeech == null;

  bool canReadAloud(String text) =>
      !notifierDisposed &&
      text.trim().isNotEmpty &&
      (_offlineSpeech?.supports(speechLanguageForText(text)) ?? true);

  bool _isCurrent(int request) =>
      !notifierDisposed && request == _speechRequest;

  Future<void> startListening({
    required ValueChanged<String> onResult,
    required String key,
  }) async {
    if (!canDictate) return;
    final request = ++_speechRequest;
    var delivered = false;
    final available = await _speech.startListening(
      onResult: (text) {
        if (!_isCurrent(request) || delivered) return;
        delivered = true;
        _isListening = false;
        _currentListeningKey = null;
        onResult(text);
        if (_isCurrent(request)) notifyListeners();
      },
    );
    if (!_isCurrent(request) || delivered) return;
    _isListening = available;
    _currentListeningKey = available ? key : null;
    notifyListeners();
  }

  Future<void> toggleListening({
    required ValueChanged<String> onResult,
    required String key,
  }) async {
    if (!canDictate) return;
    if (isListening) {
      final sameField = currentListeningKey == key;
      final stopping = stopListening();
      final request = _speechRequest;
      await stopping;
      if (sameField) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      if (!_isCurrent(request)) return;
    }
    await startListening(onResult: onResult, key: key);
  }

  Future<void> stopListening() async {
    if (notifierDisposed) return;
    _speechRequest++;
    _isListening = false;
    _currentListeningKey = null;
    final stopping = _speechService?.stopListening();
    notifyListeners();
    // Do not create the native service just to stop an unused form.
    await stopping;
  }

  Future<void> speakText({required String text}) async {
    if (notifierDisposed || text.trim().isEmpty) return;
    if (_offlineSpeech case final local?) {
      await local.speak(text, speechLanguageForText(text), fullText: true);
    } else {
      await _speech.speakText(text: text);
    }
  }

  @override
  void dispose() {
    _speechRequest++;
    _isListening = false;
    _currentListeningKey = null;
    super.dispose();
    final service = _speechService;
    if (_offlineSpeech case final local?) unawaited(local.dispose());
    if (service != null) {
      unawaited(service.stopListening());
      unawaited(service.stopSpeaking());
    }
  }
}
