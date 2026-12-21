import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/game/translation/service_translation_speech.dart';
import 'package:life_pilot/game/translation/controller_game_translation.dart';
import 'package:life_pilot/game/mario_translation/controller_game_mario_translation.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/grammar/controller_game_grammar.dart';
import 'package:life_pilot/game/grammar/model_game_grammar.dart';
import 'package:life_pilot/game/sentence/controller_game_sentence.dart';
import 'package:life_pilot/game/social/controller_game_social.dart';
import 'package:life_pilot/game/service_game_speech.dart';
import 'package:life_pilot/game/word_search/controller_game_word_search.dart';
import 'package:life_pilot/game/word_search/model_game_word_search.dart';

class _NoOnlineSpeech extends ServiceGameSpeech {
  @override
  Future<void> speak(String text) async => fail('Unexpected online speech');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/offline_translation_speech');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'device speech for translation and Mario never falls back online',
    () async {
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return call.method == 'languages' ? ['zh'] : true;
      });
      ServiceOfflineTranslationSpeech voice() =>
          ServiceOfflineTranslationSpeech(channel: channel, supported: true);
      final translation = ControllerGameTranslation(
        userName: 'device',
        service: ServiceGame(),
        gameId: 'translation',
        gameLevel: 1,
        gameName: 'Translation',
        maxQuestions: 1,
        deviceSpeechOnly: true,
        offlineSpeech: voice(),
      );
      final mario = ControllerGameMarioTranslation(
        userName: 'device',
        service: ServiceGame(),
        gameId: 'mario',
        gameLevel: 1,
        maxQuestions: 1,
        deviceSpeechOnly: true,
        offlineSpeech: voice(),
      );
      addTearDown(translation.dispose);
      addTearDown(mario.dispose);
      await Future.wait([
        translation.offlineSpeech!.initialize(),
        mario.offlineSpeech!.initialize(),
      ]);
      expect(translation.audioEnabled, isFalse);
      expect(mario.audioEnabled, isFalse);
      expect(translation.canSpeak('英翻中', true), isFalse);
      expect(mario.canSpeak('English'), isFalse);
      await translation.speak('English', '英翻中', true);
      await mario.speak('English');
      expect(calls.where((call) => call == 'speak'), isEmpty);
      await translation.speak('中文', '英翻中', false);
      await mario.speak('中文');
      expect(calls.where((call) => call == 'speak'), hasLength(2));
    },
  );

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
    var finished = false;
    final speaking = service.speak('text', 'en-US').then((_) {
      finished = true;
    });
    await service.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(finished, isTrue, reason: 'Closing must not wait for native speech');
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

  test('offline sentence and social read only installed voices', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'languages' ? ['en'] : true;
    });
    final sentenceVoice = ServiceOfflineTranslationSpeech(
      channel: channel,
      supported: true,
    );
    final socialVoice = ServiceOfflineTranslationSpeech(
      channel: channel,
      supported: true,
    );
    final service = ServiceGame();
    final sentence = ControllerGameSentence(
      userName: 'device',
      service: service,
      gameId: 'sentence',
      gameLevel: 1,
      speech: _NoOnlineSpeech(),
      deviceSpeechOnly: true,
      offlineSpeech: sentenceVoice,
    );
    final social = ControllerGameSocial(
      userName: 'device',
      service: service,
      gameId: 'social',
      gameLevel: 1,
      maxQuestions: 10,
      speech: _NoOnlineSpeech(),
      deviceSpeechOnly: true,
      offlineSpeech: socialVoice,
    );
    try {
      await Future.wait([sentenceVoice.initialize(), socialVoice.initialize()]);
      expect(sentence.audioEnabled, isTrue);
      expect(social.canSpeak('Hello'), isTrue);
      expect(social.canSpeak('你好'), isFalse);
      await sentence.speak('Make a sentence.');
      await social.speak('Hello');
      await social.speak('你好');
      expect(
        calls.where((c) => c.method == 'speak').map((c) => c.arguments['text']),
        ['Make a sentence.', 'Hello'],
      );
    } finally {
      sentence.dispose();
      social.dispose();
    }
  });

  test(
    'word search and grammar can only use the verified local English voice',
    () async {
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'languages' ? ['en'] : true;
      });
      final localWord = ServiceOfflineTranslationSpeech(
        channel: channel,
        supported: true,
      );
      final localGrammar = ServiceOfflineTranslationSpeech(
        channel: channel,
        supported: true,
      );
      final service = ServiceGame();
      final word = ControllerGameWordSearch(
        userName: 'device',
        service: service,
        gameId: 'word',
        gameLevel: 1,
        maxQuestions: 10,
        board: WordSearchBoard(8),
        currentQuestion: ModelGameWordSearch(
          questionId: 'q',
          question: 'apple',
        ),
        deviceSpeechOnly: true,
        offlineSpeech: localWord,
      );
      final grammar = ControllerGameGrammar(
        userName: 'device',
        service: service,
        gameId: 'grammar',
        gameLevel: 1,
        model: ModelGameGrammar(),
        deviceSpeechOnly: true,
        offlineSpeech: localGrammar,
      );
      try {
        await Future.wait([localWord.initialize(), localGrammar.initialize()]);
        expect(word.audioEnabled, isTrue);
        expect(grammar.audioEnabled, isTrue);
        await word.speak('apple');
        await grammar.speak('A small apple.');
        expect(
          calls
              .where((call) => call.method == 'speak')
              .map((call) => call.arguments['text']),
          ['apple', 'A small apple.'],
        );
      } finally {
        word.dispose();
        grammar.dispose();
      }
    },
  );
}
