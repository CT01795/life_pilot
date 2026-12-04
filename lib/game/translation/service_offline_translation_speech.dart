import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

/// A screen-scoped offline capability. Unsupported platforms never send text
/// to any speech implementation. The platform also rechecks voices at speak.
final class ServiceOfflineTranslationSpeech {
  ServiceOfflineTranslationSpeech({
    this.channel = const MethodChannel('life_pilot/offline_translation_speech'),
    bool? supported,
  }) : _supported =
           supported ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  final MethodChannel channel;
  final bool _supported;
  final _owner = const Uuid().v4();
  Future<void>? _initialization;
  Set<String> _languages = {};
  bool _closed = false;

  Future<void> initialize() => _initialization ??= _readLanguages();

  Future<void> _readLanguages() async {
    if (!_supported || _closed) return;
    try {
      final languages = await channel
          .invokeListMethod<String>('languages')
          .timeout(const Duration(seconds: 3));
      if (!_closed) _languages = {...?languages};
    } catch (_) {
      // An unavailable engine is not a reason to use online speech.
    }
  }

  bool supports(String tag) =>
      !_closed && _languages.contains(tag.toLowerCase().split('-').first);

  Future<void> speak(String text, String tag, {bool fullText = false}) async {
    final phrase = (fullText ? text : text.split('/').first).trim();
    if (phrase.isEmpty || _closed || !_supported) return;
    await initialize();
    if (!supports(tag)) return;
    try {
      await channel.invokeMethod<bool>('speak', {
        'owner': _owner,
        'language': tag,
        'text': phrase,
      });
    } catch (_) {
      // A failed session never takes an online speech path.
    }
  }

  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    if (!_supported || _languages.isEmpty) return;
    try {
      await channel.invokeMethod<void>('stop', {'owner': _owner});
    } catch (_) {}
  }
}
