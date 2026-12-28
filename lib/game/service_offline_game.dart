import 'dart:math';

import 'package:life_pilot/game/puzzle_map/puzzle_map_assets.dart';
import 'package:flutter/foundation.dart';

import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/game/social/model_game_social.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/game/game_question_row_rules.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/grammar/model_game_grammar.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/model_game_catalog.dart';
import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/repository_versioned_game_catalog.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/sentence/model_game_sentence.dart';
import 'package:life_pilot/game/translation/model_game_translation.dart';
import 'package:life_pilot/game/mario_translation/model_game_mario_translation.dart';
import 'package:life_pilot/game/translation/translation_game_source.dart';
import 'package:life_pilot/game/word_search/model_game_word_search.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:uuid/uuid.dart';

typedef _LocalBank = ({List<Map<String, dynamic>> rows, bool hasBank});

/// Adapts the shared game menu and games to one unlocked account.
final class ServiceOfflineGame extends ServiceGame {
  ServiceOfflineGame(this._access, this.profile, {LocalDataStore? store})
    : _store = store ?? _access.profiles.store,
      super(catalogStore: store);

  final ControllerOfflineAccess _access;
  final OfflineProfile profile;
  final LocalDataStore _store;
  Listenable get leaseChanges => _access;
  bool get isUnlocked => identical(_access.active, profile);
  late final ServiceGame questionManagementService =
      ServiceGame.offlineQuestions(_access, profile);

  Future<void> _checkUser(String user) async {
    if (user != profile.account) throw StateError('offline_session_locked');
    try {
      profile.requireResource(TableNames.gameUser);
      await _access.confirmActive(profile);
    } catch (_) {
      clearQuestionBanks();
      rethrow;
    }
  }

  @override
  Future<List<ModelGameItem>> fetchGames({bool force = false}) async {
    await _checkUser(profile.account);
    final catalog = await RepositoryVersionedGameCatalog(_store).readAvailable(
      profile.account,
      ensureCurrent: () => _access.assertActive(profile),
    );
    final rows = catalog?.rows ?? const <Map<String, dynamic>>[];
    await _checkUser(profile.account);
    final result = [
      for (final row in rows)
        if (ModelGameCatalog.offlinePracticeCategories.keys.any(
          (name) =>
              name.toLowerCase() == row['game_name']?.toString().toLowerCase(),
        ))
          if (!isPuzzleMap(row['game_name']?.toString()) ||
              verifiedPuzzleMaps.containsKey(row['level']))
            ModelGameItem.fromMap(row),
    ];
    // No online catalog is required for basic practice. These IDs never
    // become progress records or appear in cloud transfers.
    return [
      ...result,
      for (final level in verifiedPuzzleMaps.keys)
        if (!result.any(
          (row) => isPuzzleMap(row.gameName) && row.level == level,
        ))
          ModelGameItem(
            id: '${gamePracticeIdPrefix}Puzzle Map:$level',
            gameType: 'STEAM',
            gameName: 'Puzzle Map',
            level: level,
          ),
      for (final entry in ModelGameCatalog.offlinePracticeCategories.entries)
        if (!isPuzzleMap(entry.key))
          if (!result.any(
            (row) => row.gameName.toLowerCase() == entry.key.toLowerCase(),
          ))
            ModelGameItem(
              id: '$gamePracticeIdPrefix${entry.key}',
              gameType: entry.value,
              gameName: entry.key,
              level: 1,
            ),
    ]..sort(ModelGameCatalog.compareItems);
  }

  Future<List<Map<String, dynamic>>> _playable(
    String user,
    int level,
    String gameName, {
    void Function(bool)? onPresence,
  }) async {
    final game = GameQuestionSourceRules.bankGameName(gameName);
    if (game.toLowerCase() == 'social') {
      return _socialQuestions(user, level, onPresence: onPresence);
    }
    if (game.toLowerCase() == 'word and sentence builder') {
      return _sentenceQuestions(user, level, onPresence: onPresence);
    }
    if (game.toLowerCase() == 'english rpg adventure') {
      return _grammarQuestions(user, level, onPresence: onPresence);
    }
    return _cachedQuestions(
      user,
      level,
      GameQuestionSourceRules.translationTable,
      (row) => GameQuestionRowRules.isPlayableAtLevel(
        Map<String, dynamic>.from(row),
        level,
        gameName: game,
      ),
      variant: game.toLowerCase(),
      onPresence: onPresence,
      inBank: (row) => GameQuestionSourceRules.groupMatchesGame(
        game,
        parseStringValue(row['group']),
      ),
      project: (rows) {
        if (game.toLowerCase() ==
            GameQuestionSourceRules.chineseEnglishBank.toLowerCase()) {
          return List.unmodifiable(
            GameQuestionRowRules.marioQuestions(rows, level),
          );
        }
        final answers = <String>{};
        final wordSearch = game.toLowerCase() == 'word searching';
        return List.unmodifiable([
          for (final row in rows)
            if (row['question'] is String &&
                (row['question'] as String).trim().isNotEmpty &&
                (wordSearch ||
                    (row['answer'] is String &&
                        (row['answer'] as String).trim().isNotEmpty &&
                        answers.add(
                          (row['answer'] as String).trim().toLowerCase(),
                        ))))
              row,
        ]);
      },
    );
  }

  static List<Map<String, dynamic>> _socialChoices(Map row) {
    final raw = row['choices'];
    if (raw is! List) return [];
    final choices =
        <Map<String, dynamic>>[
          for (final choice in raw.whereType<Map>())
            if (choice['option_text'] is String &&
                (choice['option_text'] as String).trim().isNotEmpty)
              Map<String, dynamic>.from(choice),
        ]..sort(
          (a, b) =>
              parseIntValue(b['score']).compareTo(parseIntValue(a['score'])),
        );
    final seen = <String>{};
    return choices
        .where((choice) => seen.add((choice['option_text'] as String).trim()))
        .take(3)
        .toList();
  }

  final _questionBanks = <(String, int, String), (int, Future<_LocalBank>)>{};
  int _sessionEpoch = 0;
  final _random = Random();

  void clearQuestionBanks() {
    _sessionEpoch++;
    _questionBanks.clear();
  }

  Future<List<Map<String, dynamic>>> _socialQuestions(
    String user,
    int level, {
    void Function(bool)? onPresence,
  }) => _cachedQuestions(
    user,
    level,
    TableNames.gameSocialScenarios,
    (row) =>
        GameQuestionRowRules.isPlayableAtLevel(
          Map<String, dynamic>.from(row),
          level,
        ) &&
        parseStringValue(row['scene']).trim().isNotEmpty &&
        _socialChoices(row).length == 3,
    onPresence: onPresence,
  );

  Future<List<Map<String, dynamic>>> _cachedQuestions(
    String user,
    int level,
    String resource,
    bool Function(Map row) matches, {
    String variant = '',
    bool Function(Map row)? inBank,
    void Function(bool)? onPresence,
    List<Map<String, dynamic>> Function(List<Map<String, dynamic>>)? project,
  }) async {
    final key = (resource, level, variant);
    final session = _sessionEpoch;
    void assertBankOpen() {
      if (_sessionEpoch != session) {
        throw StateError('local_question_bank_closed');
      }
    }

    while (true) {
      await _checkUser(user);
      assertBankOpen();
      final revision = _store.questionBankRevision(user, resource);
      final saved = _questionBanks[key];
      var hasBank = false;
      final work = saved?.$1 == revision
          ? saved!.$2
          : _store
                .readOnlyMatchingRows(
                  owner: user,
                  resource: resource,
                  matches: (row) {
                    // Record presence in this existing scan, without changing
                    // which rows are returned to the game.
                    if (!hasBank && (inBank?.call(row) ?? true)) hasBank = true;
                    return matches(row);
                  },
                )
                .then(
                  (rows) => (
                    rows: project == null ? rows : project(rows),
                    hasBank: hasBank,
                  ),
                );
      _questionBanks[key] = (revision, work);
      try {
        final bank = await work;
        await _checkUser(user);
        assertBankOpen();
        if (_store.questionBankRevision(user, resource) == revision) {
          onPresence?.call(bank.hasBank);
          return bank.rows;
        }
      } catch (_) {
        if (identical(_questionBanks[key]?.$2, work)) {
          _questionBanks.remove(key);
        }
        rethrow;
      }
    }
  }

  @override
  Future<ModelGameSocial> fetchSocialQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final rows = await _socialQuestions(userName, level);
    if (rows.isEmpty) throw StateError('local_question_bank_empty');
    final row = rows[_random.nextInt(rows.length)];
    final choices = _socialChoices(row);
    final correct = choices.first['option_text'] as String;
    choices.shuffle();
    return ModelGameSocial(
      id: parseStringValue(row['id']),
      scene: parseStringValue(row['scene']),
      correctAnswer: correct,
      options: [for (final choice in choices) choice['option_text'] as String],
      scores: [for (final choice in choices) parseIntValue(choice['score'])],
      optionExplanations: [
        for (final choice in choices)
          parseOptionalStringValue(choice['feedback']),
      ],
    );
  }

  @override
  Future<void> submitSocialAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _checkUser(userName);
    await _save(TableNames.gameSocialUser, {
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
    });
  }

  Future<List<Map<String, dynamic>>> _grammarQuestions(
    String user,
    int level, {
    void Function(bool)? onPresence,
  }) => _cachedQuestions(user, level, GameQuestionSourceRules.grammarTable, (
    row,
  ) {
    if (!GameQuestionRowRules.isPlayableAtLevel(
          Map<String, dynamic>.from(row),
          level,
        ) ||
        row['question'] is! String ||
        (row['question'] as String).trim().isEmpty ||
        row['answer'] is! String ||
        (row['answer'] as String).trim().isEmpty ||
        row['options'] is! String) {
      return false;
    }
    final options = (row['options'] as String)
        .split('_')
        .where((part) => part.trim().isNotEmpty)
        .toSet();
    return options.length >= 2 && options.contains(row['answer']);
  }, onPresence: onPresence);

  @override
  Future<ModelGameGrammarQuestion> fetchGrammarQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final rows = await _grammarQuestions(userName, level);
    if (rows.isEmpty) throw StateError('local_question_bank_empty');
    final row = rows[_random.nextInt(rows.length)];
    return ModelGameGrammarQuestion(
      questionId: row['id'] as String,
      question: row['question'] as String,
      correctAnswer: row['answer'] as String,
      type: row['group'] as String? ?? '',
      options: (row['options'] as String)
          .split('_')
          .where((part) => part.trim().isNotEmpty)
          .toSet()
          .toList(),
    );
  }

  @override
  Future<void> submitGrammarAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _checkUser(userName);
    await _save(TableNames.gameGrammarUser, {
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
    });
  }

  Future<List<Map<String, dynamic>>> _sentenceQuestions(
    String user,
    int level, {
    void Function(bool)? onPresence,
  }) => _cachedQuestions(
    user,
    level,
    GameQuestionSourceRules.sentenceTable,
    (row) =>
        GameQuestionRowRules.isPlayableAtLevel(
          Map<String, dynamic>.from(row),
          level,
        ) &&
        row['answer'] is String &&
        (row['answer'] as String).trim().isNotEmpty &&
        row['question'] is String &&
        (row['question'] as String)
            .split('_')
            .every((part) => part.trim().isNotEmpty),
    onPresence: onPresence,
  );

  @override
  Future<ModelGameSentence> fetchSentenceQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final rows = await _sentenceQuestions(userName, level);
    if (rows.isEmpty) throw StateError('local_question_bank_empty');
    final row = rows[_random.nextInt(rows.length)];
    final question = row['question'] as String;
    return ModelGameSentence(
      questionId: row['id'] as String,
      question: question,
      correctAnswer: row['answer'] as String,
      type: row['group'] as String? ?? '',
      options: question.split('_'),
    );
  }

  @override
  Future<void> submitSentenceAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _checkUser(userName);
    await _save(TableNames.gameSentenceUser, {
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
    });
  }

  @override
  Future<ModelGameWordSearch> fetchWordSearchQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final rows = await _playable(userName, level, 'Word Searching');
    if (rows.isEmpty) throw StateError('local_question_bank_empty');
    final row = rows[_random.nextInt(rows.length)];
    return ModelGameWordSearch(
      questionId: row['id'] as String,
      question: (row['question'] as String).trim(),
      found: false,
    );
  }

  @override
  Future<void> submitWordSearchAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _checkUser(userName);
    await _save(TableNames.gameWordSearchUser, {
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
    });
  }

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    String questionBank = 'admin',
  }) async {
    var hasBank = false;
    final rows = await _playable(
      profile.account,
      level,
      gameName,
      onPresence: (value) => hasBank = value,
    );
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: rows.length,
      hasLocalBank: hasBank,
    );
  }

  @override
  Future<ModelGameMarioTranslation> fetchMarioTranslationQuestion(
    String userName,
    int level, {
    String questionBank = 'my',
  }) async {
    final rows = [
      ...await _playable(
        userName,
        level,
        GameQuestionSourceRules.chineseEnglishBank,
      ),
    ]..shuffle(_random);
    if (rows.length < 3) throw const OfflineTranslationQuestionUnavailable();
    final question = rows.first;
    return ModelGameMarioTranslation(
      questionId: question['id'] as String,
      question: question['question'] as String,
      correctAnswer: question['answer'] as String,
      options: [for (final row in rows.take(3)) row['answer'] as String]
        ..shuffle(_random),
    );
  }

  @override
  Future<ModelGameTranslation> fetchTranslationQuestion(
    String userName,
    int level,
    String gameName, {
    String questionBank = 'admin',
  }) async {
    final rows = await _playable(userName, level, gameName);
    if (rows.length < 3) throw const OfflineTranslationQuestionUnavailable();
    final picks = <int>{};
    while (picks.length < 3) {
      picks.add(_random.nextInt(rows.length));
    }
    final first = rows[picks.first];
    return ModelGameTranslation(
      questionId: first['id'] as String,
      question: first['question'] as String,
      group: first['group'] as String? ?? '',
      correctAnswer: first['answer'] as String,
      options: [for (final index in picks) rows[index]['answer'] as String]
        ..shuffle(),
    );
  }

  @override
  Future<Set<String>> getSynonyms(String question) async {
    await _checkUser(profile.account);
    return const {};
  }

  Future<void> _save(String resource, Map<String, Object?> fields) {
    final id = const Uuid().v4();
    return _store.putOffline(
      profile: profile,
      resource: resource,
      id: id,
      data: {
        ...fields,
        'id': id,
        'owner_id': profile.userId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      syncState: LocalSyncState.localOnly,
      assertActive: () => _access.assertActive(profile),
    );
  }

  @override
  Future<void> submitTranslationAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _checkUser(userName);
    await _save(TableNames.gameTranslationUser, {
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
    });
  }

  @override
  Future<void> saveUserGameScore({
    required String newUserName,
    required double newScore,
    required String? newGameId,
    bool? newIsPass,
  }) async {
    await _checkUser(newUserName);
    if (newScore < 2 || newGameId == null || isGamePracticeId(newGameId)) {
      return;
    }
    await _save(TableNames.gameUser, {
      'game_id': newGameId,
      'score': newScore,
      'name': newUserName,
      'is_pass': newIsPass,
    });
  }

  @override
  Future<GameProgressWindow> fetchUserProgressWindow({
    required String userName,
    required String gameType,
    required String gameName,
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) async {
    await _checkUser(userName);
    final games = {
      for (final game in await fetchGames())
        if (game.gameType == gameType && game.gameName == gameName)
          game.id: game,
    };
    final records = await _store.readOnlyMatchingRows(
      owner: profile.account,
      resource: TableNames.gameUser,
      matches: (row) =>
          games.containsKey(row['game_id']) && row['name'] == userName,
    );
    await _checkUser(userName);
    final all =
        [
          for (final record in records)
            ModelGameUser.fromMap({
              ...record,
              'game_type': gameType,
              'game_name': gameName,
              'level': games[record['game_id']]!.level,
            }),
        ]..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
    return ServiceGame.localProgressWindow(
      all,
      dateFrom: dateFrom,
      dateTo: dateTo,
      includeLatestFallback: includeLatestFallback,
    );
  }
}
