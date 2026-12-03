import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/game/translation/service_translation_speech.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/offline_translation_speech');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'only the requested installed language can reach the local speaker',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'languages' ? ['zh'] : true;
      });
      final service = ServiceOfflineTranslationSpeech(
        channel: channel,
        supported: true,
      );
      await service.initialize();
      expect(service.supports(translationSpeechLanguage('英翻中', true)), isFalse);
      expect(service.supports(translationSpeechLanguage('英翻中', false)), isTrue);
      await service.speak('English', 'en-US');
      await service.speak('中文 / 說明', 'zh-TW');
      await service.dispose();
      expect(calls.map((call) => call.method), ['languages', 'speak', 'stop']);
      expect(calls[1].arguments['text'], '中文');
      expect(calls[2].arguments['owner'], calls[1].arguments['owner']);
    },
  );

  test('disposal invalidates pending language discovery', () async {
    final reply = Completer<List<String>>();
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return reply.future;
    });
    final service = ServiceOfflineTranslationSpeech(
      channel: channel,
      supported: true,
    );
    final speaking = service.speak('text', 'en-US');
    await service.dispose();
    reply.complete(['en']);
    await speaking;
    expect(service.supports('en'), isFalse);
    expect(calls, ['languages']);
  });

  test('unsupported platform does not invoke the channel', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      fail('Unsupported platforms must not invoke speech');
    });
    final service = ServiceOfflineTranslationSpeech(
      channel: channel,
      supported: false,
    );
    await service.speak('text', 'en-US');
    expect(service.supports('en-US'), isFalse);
  });
}
