import 'package:flutter_tts/flutter_tts.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/tts/native_speech.dart';

class GamePromptSpeech {
  GamePromptSpeech({this._tts});

  final FlutterTts? _tts;
  NativeSpeech? _speech;
  bool _disposed = false;

  Future<void> speak({
    required String text,
    required String languageCode,
  }) async {
    final prompt = text.split('/').first.trim();
    if (_disposed || prompt.isEmpty) return;
    try {
      final speech = _speech ??= NativeSpeech(tts: _tts);
      await speech.speak(prompt, languageCode: languageCode);
    } catch (error, stackTrace) {
      logger.w(
        'Game prompt playback failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _speech?.dispose();
  }
}
