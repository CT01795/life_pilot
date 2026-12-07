import 'dart:async';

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
  Completer<void>? _initialization;
  Timer? _languageTimeout;
  Set<String> _languages = {};
  bool _closed = false;

  Future<void> initialize() {
    if (!_supported || _closed) return Future<void>.value();
    if (_initialization case final pending?) return pending.future;
    final pending = _initialization = Completer<void>();
    _languageTimeout = Timer(const Duration(seconds: 3), _finishDiscovery);
    unawaited(_readLanguages(pending));
    return pending.future;
  }

  Future<void> _readLanguages(Completer<void> pending) async {
    try {
      final languages = await channel.invokeListMethod<String>('languages');
      if (!_closed && !pending.isCompleted) _languages = {...?languages};
    } catch (_) {
      // An unavailable engine is not a reason to use online speech.
    } finally {
      _finishDiscovery();
    }
  }

  void _finishDiscovery() {
    _languageTimeout?.cancel();
    _languageTimeout = null;
    final pending = _initialization;
    if (pending != null && !pending.isCompleted) pending.complete();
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
    _finishDiscovery();
    if (!_supported || _languages.isEmpty) return;
    try {
      await channel.invokeMethod<void>('stop', {'owner': _owner});
    } catch (_) {}
  }
}
