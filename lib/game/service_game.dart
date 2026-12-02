import 'dart:async';
import 'dart:math';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/game/question_page_reader.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/game_question_row_rules.dart';
import 'package:life_pilot/game/model_question_bank.dart';

export 'package:life_pilot/game/model_question_bank.dart';

import 'package:life_pilot/game/question_bank_availability.dart';

export 'package:life_pilot/game/question_bank_availability.dart';

import 'package:life_pilot/game/grammar/model_game_grammar.dart';
import 'package:life_pilot/game/mario_translation/model_game_mario_translation.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/sentence/model_game_sentence.dart';
import 'package:life_pilot/game/social/model_game_social.dart';
import 'package:life_pilot/game/speaking/model_game_speaking.dart';
import 'package:life_pilot/game/translation/model_game_translation.dart';
import 'package:life_pilot/game/translation/translation_game_source.dart';
import 'package:life_pilot/game/word_search/model_game_word_search.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/repository_session_reads.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/game/repository_versioned_game_catalog.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:uuid/uuid.dart';

class DuplicateGameQuestionException implements Exception {
  const DuplicateGameQuestionException();
}

class DuplicateGameLevelException implements Exception {
  const DuplicateGameLevelException();
}

class GameQuestionHasAnswersException implements Exception {
  const GameQuestionHasAnswersException();
}

class ServiceGame implements TranslationGameSource {
  ServiceGame({LocalDataStore? catalogStore})
    : _deviceQuestions = null,
      _catalogStore = catalogStore ?? LocalDataStore.instance;

  ServiceGame.offlineQuestions(
    ControllerOfflineAccess access,
    OfflineProfile profile,
  ) : _deviceQuestions = (access: access, profile: profile),
      _catalogStore = access.profiles.store;

  final ({ControllerOfflineAccess access, OfflineProfile profile})?
  _deviceQuestions;
  bool get isOfflineQuestionManagement => _deviceQuestions != null;
  ControllerOfflineAccess? get offlineQuestionAccess =>
      _deviceQuestions?.access;
  bool get offlineQuestionActive {
    final local = _deviceQuestions;
    return local == null || identical(local.access.active, local.profile);
  }

  LocalDataStore get _questionStore =>
      _deviceQuestions?.access.profiles.store ?? LocalDataStore.instance;
  String? get _questionUserId =>
      _deviceQuestions?.profile.userId ?? supabase.auth.currentUser?.id;

  final LocalDataStore _catalogStore;
  static const _grammarQuestionTable = GameQuestionSourceRules.grammarTable;
  static const _sentenceQuestionTable = GameQuestionSourceRules.sentenceTable;
  static const _translationQuestionTable =
      GameQuestionSourceRules.translationTable;
  static const localGameListCache = 'local_game_list_cache';
  final Map<String, Future<List<ModelGameUser>>> _localProgressRequests = {};

  String get _ownerEmail =>
      _deviceQuestions?.profile.account ??
      supabase.auth.currentUser?.email?.toLowerCase() ??
      (throw StateError('User must be signed in'));

  Future<bool> get _storesLocally async {
    if (_deviceQuestions case final local?) {
      local.profile.requireResource(TableNames.gameUser);
      await local.access.confirmActive(local.profile);
      return true;
    }
    return await LocalDataStore.instance.preferredLocation(_ownerEmail) ==
        DataStorageLocation.local;
  }

  Future<List<Map<String, dynamic>>> _localQuestions(String tableName) async {
    final rows = await _questionStore.readOnlyRows(
      owner: _ownerEmail,
      resource: tableName,
    );
    if (_deviceQuestions case final local?) {
      await local.access.confirmActive(local.profile);
    }
    return rows;
  }

  Future<void> _putLocalQuestion({
    required String resource,
    required String id,
    required Map<String, Object?> data,
    LocalSyncState syncState = LocalSyncState.localOnly,
  }) {
    if (_deviceQuestions case final local?) {
      return _questionStore.putOffline(
        profile: local.profile,
        assertActive: () => local.access.assertActive(local.profile),
        resource: resource,
        id: id,
        data: data,
        syncState: syncState,
        expectedExisting: syncState == LocalSyncState.modifiedLocally,
      );
    }
    return _questionStore.put(
      owner: _ownerEmail,
      resource: resource,
      id: id,
      data: data,
      syncState: syncState,
    );
  }

  Future<void> _deleteLocalQuestion({
    required String resource,
    required String id,
  }) {
    if (_deviceQuestions case final local?) {
      return _questionStore.deleteOffline(
        profile: local.profile,
        resource: resource,
        id: id,
        assertActive: () => local.access.assertActive(local.profile),
      );
    }
    return _questionStore.delete(
      owner: _ownerEmail,
      resource: resource,
      id: id,
    );
  }

  Future<bool> _hasLocalDuplicate({
    required String tableName,
    required String question,
    required String answer,
    required String group,
    String? excludingId,
  }) async {
    final questionKey = GameQuestionRowRules.duplicateKey(question);
    final answerKey = GameQuestionRowRules.duplicateKey(answer);
    final groupKey = normalizeStringValue(group);
    return await _questionStore.readOnlyFirstMatchingRow(
          owner: _ownerEmail,
          resource: tableName,
          matches: (row) => GameQuestionRowRules.isDuplicateRow(
            row,
            questionKey: questionKey,
            answerKey: answerKey,
            groupKey: groupKey,
            excludingId: excludingId,
          ),
        ) !=
        null;
  }

  Future<void> _insertAnswer(
    String tableName,
    Map<String, Object?> values,
  ) async {
    if (await _storesLocally) {
      final id = const Uuid().v4();
      await LocalDataStore.instance.put(
        owner: _ownerEmail,
        resource: tableName,
        id: id,
        data: {Fields.id: id, ...values},
      );
      return;
    }
    await supabase.from(tableName).insert(values);
  }

  String get _currentUserId {
    final userId = _questionUserId;
    if (userId == null) throw StateError('User must be signed in');
    return userId;
  }

  //------------------------- 共用 -------------------------
  @override
  Future<void> saveUserGameScore({
    required String newUserName,
    required double newScore,
    required String? newGameId,
    bool? newIsPass,
  }) async {
    if (newScore == 0 || newScore < 2) {
      //不紀錄0分
      return;
    }
    if (await _storesLocally) {
      final id = const Uuid().v4();
      await LocalDataStore.instance.put(
        owner: _ownerEmail,
        resource: TableNames.gameUser,
        id: id,
        data: {
          Fields.id: id,
          'owner_id': _currentUserId,
          'game_id': newGameId,
          'score': newScore,
          'name': newUserName,
          'is_pass': newIsPass,
          Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
        },
      );
      invalidateLocalProgress();
      return;
    }
    await supabase.from(TableNames.gameUser).insert({
      'owner_id': _currentUserId,
      'game_id': newGameId,
      'score': newScore,
      'name': newUserName,
      'is_pass': newIsPass,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<ModelGameItem>> fetchGames({bool force = false}) async {
    final client = supabase;
    final session = client.auth.currentSession;
    final owner = _ownerEmail;
    final local =
        await _catalogStore.preferredLocation(owner) ==
        DataStorageLocation.local;
    if (session == null ||
        client.auth.currentSession?.accessToken != session.accessToken) {
      throw StateError('Game catalog account changed');
    }
    return RepositorySessionReads(client).read(
      'game-catalog',
      (owner, local, force && local),
      () async {
        if (force && local) {
          final result = await RepositoryVersionedGameCatalog(_catalogStore)
              .refresh(
                client,
                owner,
                ensureCurrent: () {
                  if (client.auth.currentSession?.accessToken !=
                      session.accessToken) {
                    throw StateError('Game catalog account changed');
                  }
                },
              );
          return _mapAndSortGames(result.catalog.rows);
        }
        return _readGameCatalog(client, owner, local, session.accessToken);
      },
    );
  }

  Future<List<ModelGameItem>> _readGameCatalog(
    SupabaseClient client,
    String owner,
    bool local,
    String token,
  ) async {
    if (local) {
      final snapshot = await RepositoryVersionedGameCatalog(
        _catalogStore,
      ).read(owner);
      if (snapshot != null) return _mapAndSortGames(snapshot.rows);
      final cached = await _catalogStore.list(
        owner: owner,
        resource: localGameListCache,
      );
      if (cached.isNotEmpty) return _mapAndSortGames(cached);
    }

    if (client.auth.currentSession?.accessToken != token) {
      throw StateError('Game catalog account changed');
    }
    final data = await client
        .from(TableNames.gameList)
        .select('id,game_type,game_name,level')
        .order('game_type', ascending: true)
        .order('game_name', ascending: true)
        .order('level', ascending: true);

    // 轉成 GameItem
    final rows = (data as List<dynamic>)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
    // Do not block the first game screen on hundreds of IndexedDB writes.
    // The cloud response is already usable; the cache is warmed in the
    // background for the next visit.
    if (client.auth.currentSession?.accessToken == token) {
      unawaited(
        _cacheGameListFor(owner, rows).catchError((Object _) {
          // The cloud list remains usable if the optional local cache fails.
        }),
      );
    }
    return _mapAndSortGames(rows);
  }

  Future<void> _cacheGameListFor(
    String owner,
    Iterable<Map<String, dynamic>> rows,
  ) async {
    await Future.wait(
      rows.map((row) {
        final id = parseStringValue(row[Fields.id]);
        if (id.isEmpty) return Future<void>.value();
        return _catalogStore.put(
          owner: owner,
          resource: localGameListCache,
          id: id,
          data: Map<String, Object?>.from(row),
        );
      }),
    );
  }

  List<ModelGameItem> _mapAndSortGames(Iterable<Map<String, dynamic>> rows) {
    final games = rows.map(ModelGameItem.fromMap).toList();
    games.sort((a, b) {
      final typeOrder = a.gameType.compareTo(b.gameType);
      if (typeOrder != 0) return typeOrder;
      final nameOrder = a.gameName.compareTo(b.gameName);
      if (nameOrder != 0) return nameOrder;
      return a.level.compareTo(b.level);
    });
    return games;
  }

  Future<GameProgressWindow> fetchUserProgressWindow({
    required String userName,
    required String gameType,
    required String gameName,
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) async {
    if (await _storesLocally) {
      final all = await _localProgress(userName, gameType, gameName);
      return localProgressWindow(
        all,
        dateFrom: dateFrom,
        dateTo: dateTo,
        includeLatestFallback: includeLatestFallback,
      );
    }
    final result = await supabase.rpc(
      'get_my_game_progress_window',
      params: {
        'p_game_type': gameType,
        'p_game_name': gameName,
        'p_from': dateFrom.toUtc().toIso8601String(),
        'p_until': DateTime(
          dateTo.year,
          dateTo.month,
          dateTo.day + 1,
        ).toUtc().toIso8601String(),
        'p_include_latest': includeLatestFallback,
      },
    );
    if (result is! Map || result['rows'] is! List) {
      throw const FormatException('Invalid game progress window');
    }
    return GameProgressWindow(
      rows: List<Map<String, dynamic>>.from(
        result['rows'] as List,
      ).map(ModelGameUser.fromMap).toList(growable: false),
      highestPassedLevel: parseIntValue(result['highest_passed_level']),
      nextDate: tryParseDateTimeValue(result['next_date'], toLocal: true),
    );
  }

  static GameProgressWindow localProgressWindow(
    List<ModelGameUser> all, {
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) {
    final upper = DateTime(dateTo.year, dateTo.month, dateTo.day + 1);
    var rows = all.where((row) {
      final date = row.createdAt;
      return date != null && !date.isBefore(dateFrom) && date.isBefore(upper);
    }).toList();
    if (includeLatestFallback && rows.isEmpty && all.isNotEmpty) {
      rows = [all.first];
    }
    final firstDate = rows.length == 1 ? rows.first.createdAt : null;
    final boundary = firstDate != null && firstDate.isBefore(dateFrom)
        ? firstDate
        : dateFrom;
    int highest = 0;
    DateTime? nextDate;
    for (final row in all) {
      final date = row.createdAt;
      if (nextDate == null && date != null && date.isBefore(boundary)) {
        nextDate = date;
      }
      if (row.isPass ?? false) highest = max(highest, row.level ?? 0);
    }
    return GameProgressWindow(
      rows: rows,
      highestPassedLevel: highest,
      nextDate: nextDate,
    );
  }

  Future<List<ModelGameUser>> _localProgress(
    String userName,
    String gameType,
    String gameName,
  ) {
    final key = '${userName.toLowerCase()}|$gameType|$gameName';
    return _localProgressRequests.putIfAbsent(
      key,
      () => _loadLocalProgress(userName, gameType, gameName),
    );
  }

  Future<List<ModelGameUser>> _loadLocalProgress(
    String userName,
    String gameType,
    String gameName,
  ) async {
    final owner = _ownerEmail;
    // Keep the same ID mapping semantics before selecting one game.
    final catalog = {for (final game in await fetchGames()) game.id: game};
    final games = {
      for (final game in catalog.values)
        if (game.gameType == gameType && game.gameName == gameName)
          game.id: game,
    };
    if (games.isEmpty) return [];
    final normalizedName = normalizeStringValue(userName);
    final rows = await LocalDataStore.instance.readOnlyMatchingRows(
      owner: owner,
      resource: TableNames.gameUser,
      matches: (row) =>
          games.containsKey(parseOptionalStringValue(row['game_id'])) &&
          normalizeStringValue(row['name']) == normalizedName,
    );
    final result = <ModelGameUser>[];
    for (final row in rows) {
      final game = games[parseOptionalStringValue(row['game_id'])]!;
      result.add(
        ModelGameUser.fromMap({
          ...row,
          'game_type': game.gameType,
          'game_name': game.gameName,
          'level': game.level,
        }),
      );
    }
    result.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return result;
  }

  void invalidateLocalProgress() => _localProgressRequests.clear();

  Future<void> addGrammarQuestion({
    required String question,
    required String answer,
    required String group,
    required int level,
    required List<String> options,
  }) async {
    await _insertQuestion(_grammarQuestionTable, {
      'question': question.trim(),
      'answer': answer.trim(),
      'group': group.trim(),
      'level': level,
      'options': options.map((option) => option.trim()).join('_'),
    });
  }

  Future<void> addSentenceQuestion({
    required String question,
    required String answer,
    required String group,
    required int level,
  }) async {
    await _insertQuestion(_sentenceQuestionTable, {
      'question': question.trim(),
      'answer': answer.trim(),
      'group': group.trim(),
      'level': level,
    });
  }

  Future<void> addTranslationQuestion({
    required String question,
    required String answer,
    required String group,
    required int level,
  }) async {
    await _insertQuestion(_translationQuestionTable, {
      'question': question.trim(),
      'answer': answer.trim(),
      'group': group.trim(),
      'level': level,
    });
  }

  Future<void> addSocialQuestion({
    required String title,
    required String scene,
    required String category,
    required int level,
    required List<Map<String, dynamic>> choices,
  }) async {
    try {
      if (await _storesLocally) {
        final duplicate =
            (await _localQuestions(TableNames.gameSocialScenarios)).any(
              (row) =>
                  normalizeStringValue(row['category']) ==
                      normalizeStringValue(category) &&
                  GameQuestionRowRules.duplicateKey(row['scene']) ==
                      GameQuestionRowRules.duplicateKey(scene),
            );
        if (duplicate) {
          throw const DuplicateGameQuestionException();
        }
        final id = const Uuid().v4();
        await _putLocalQuestion(
          resource: TableNames.gameSocialScenarios,
          id: id,
          data: {
            Fields.id: id,
            'title': title.trim(),
            'scene': scene.trim(),
            'category': category.trim(),
            'level': level,
            'is_active': true,
            'owner_id': _currentUserId,
            'choices': choices,
          },
        );
        return;
      }
      await supabase.rpc(
        'create_my_social_question',
        params: {
          'p_title': title.trim(),
          'p_scene': scene.trim(),
          'p_category': category.trim(),
          'p_level': level,
          'p_choices': choices,
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const DuplicateGameQuestionException();
      }
      rethrow;
    }
  }

  Future<void> updateSocialQuestion({
    required String id,
    required String title,
    required String scene,
    required String category,
    required List<Map<String, dynamic>> choices,
  }) async {
    try {
      if (await _storesLocally) {
        final rows = await _localQuestions(TableNames.gameSocialScenarios);
        final row = rows
            .where((item) => parseOptionalStringValue(item[Fields.id]) == id)
            .firstOrNull;
        if (row == null) {
          throw StateError('Local social question not found.');
        }
        final duplicate = rows.any(
          (item) =>
              parseOptionalStringValue(item[Fields.id]) != id &&
              normalizeStringValue(item['category']) ==
                  normalizeStringValue(category) &&
              GameQuestionRowRules.duplicateKey(item['scene']) ==
                  GameQuestionRowRules.duplicateKey(scene),
        );
        if (duplicate) {
          throw const DuplicateGameQuestionException();
        }
        await _putLocalQuestion(
          resource: TableNames.gameSocialScenarios,
          id: id,
          data: {
            ...row,
            'title': title.trim(),
            'scene': scene.trim(),
            'category': category.trim(),
            'choices': choices,
          },
          syncState: LocalSyncState.modifiedLocally,
        );
        return;
      }
      await supabase.rpc(
        'update_my_social_question',
        params: {
          'p_scenario_id': id,
          'p_title': title.trim(),
          'p_scene': scene.trim(),
          'p_category': category.trim(),
          'p_choices': choices,
        },
      );
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const DuplicateGameQuestionException();
      }
      rethrow;
    }
  }

  Future<MySocialQuestionPage> fetchMySocialQuestions({
    String keyword = '',
    String? category,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    final localMode = await _storesLocally;
    if (!localMode) {
      final page = await readQuestionPage(
        offset: offset,
        limit: limit,
        fetch: (pageOffset, pageLimit) async =>
            await supabase.rpc(
                  'get_my_social_questions_page',
                  params: {
                    'p_keyword': keyword.trim(),
                    'p_category': category,
                    'p_status': status,
                    'p_offset': pageOffset,
                    'p_limit': pageLimit,
                  },
                )
                as List<dynamic>,
      );
      return MySocialQuestionPage(
        questions: page.rows
            .map(
              (row) => MySocialQuestion.fromJson(row, sortChoicesByScore: true),
            )
            .toList(),
        totalCount: page.totalCount,
        hasMore: page.hasMore,
      );
    }
    final localRows = await _localQuestions(TableNames.gameSocialScenarios);
    return _localSocialQuestionPage(
      localRows,
      keyword,
      category,
      status,
      offset,
      limit,
    ).page;
  }

  MySocialQuestionManagementPage _localSocialQuestionPage(
    List<Map<String, dynamic>> localRows,
    String keyword,
    String? category,
    String status,
    int offset,
    int limit, {
    bool includeCategories = false,
  }) {
    final normalizedKeyword = normalizeStringValue(keyword);
    final questions = <MySocialQuestion>[];
    final categories = <String>{};
    var total = 0;
    for (final row in localRows) {
      if (includeCategories) {
        final value = parseStringValue(row['category']);
        if (value.isNotEmpty) categories.add(value);
      }
      if (category != null && row['category'] != category) continue;
      if (!GameQuestionRowRules.matchesStatus(row['is_active'], status)) {
        continue;
      }
      if (normalizedKeyword.isNotEmpty &&
          !normalizeStringValue(row['title']).contains(normalizedKeyword) &&
          !normalizeStringValue(row['scene']).contains(normalizedKeyword)) {
        continue;
      }
      if (total >= offset && questions.length < limit) {
        questions.add(MySocialQuestion.fromJson(row));
      }
      total++;
    }
    return (
      page: MySocialQuestionPage(
        questions: questions,
        totalCount: total,
        hasMore: offset + limit < total,
      ),
      categories: categories.toList()..sort(),
    );
  }

  Future<MySocialQuestionManagementPage> fetchMySocialQuestionManagementPage({
    String keyword = '',
    String? category,
    String status = 'all',
    int limit = 20,
  }) async {
    if (limit < 1 || limit > 50) {
      throw ArgumentError('Invalid question page limit');
    }
    List<String> categories(Iterable<dynamic> values) =>
        values
            .map(parseStringValue)
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    if (await _storesLocally) {
      final rows = await _localQuestions(TableNames.gameSocialScenarios);
      return _localSocialQuestionPage(
        rows,
        keyword,
        category,
        status,
        0,
        limit,
        includeCategories: true,
      );
    }
    final response = await supabase.rpc(
      'get_my_social_question_management_page',
      params: {
        'p_keyword': keyword.trim(),
        'p_category': category,
        'p_status': status,
        'p_limit': limit,
      },
    );
    if (response is! Map ||
        response['rows'] is! List ||
        response['categories'] is! List ||
        response['has_more'] is! bool) {
      throw const FormatException('Invalid social question management page');
    }
    final rows = (response['rows'] as List).cast<Map>();
    final visible = rows.take(limit);
    final hasMore = response['has_more'] as bool;
    return (
      page: MySocialQuestionPage(
        questions: visible
            .map(
              (row) => MySocialQuestion.fromJson(
                Map<String, dynamic>.from(row),
                sortChoicesByScore: true,
              ),
            )
            .toList(),
        totalCount: max(
          visible.length + (hasMore ? 1 : 0),
          rows.isEmpty ? 0 : tryParseIntValue(rows.first['total_count']) ?? 0,
        ),
        hasMore: hasMore,
      ),
      categories: categories(response['categories'] as List),
    );
  }

  Future<void> createGameLevel({
    required String gameType,
    required String gameName,
    required int level,
  }) async {
    final client = supabase;
    try {
      await client.rpc(
        'create_game_level',
        params: {
          'p_game_type': gameType.trim(),
          'p_game_name': gameName.trim(),
          'p_level': level,
        },
      );
      RepositorySessionReads(client).invalidate('game-catalog');
    } on PostgrestException catch (error) {
      if (error.code == '23505') throw const DuplicateGameLevelException();
      rethrow;
    }
  }

  Future<void> setMySocialQuestionActive({
    required String id,
    required bool isActive,
  }) async {
    if (await _storesLocally) {
      final rows = await _localQuestions(TableNames.gameSocialScenarios);
      final row = rows
          .where((item) => parseOptionalStringValue(item[Fields.id]) == id)
          .firstOrNull;
      if (row == null) {
        throw StateError('Local social question not found.');
      }
      await _putLocalQuestion(
        resource: TableNames.gameSocialScenarios,
        id: id,
        data: {...row, 'is_active': isActive},
        syncState: LocalSyncState.modifiedLocally,
      );
      return;
    }
    await supabase.rpc(
      'set_my_social_question_active',
      params: {'p_scenario_id': id, 'p_is_active': isActive},
    );
  }

  Future<void> deleteMySocialQuestion(String id) async {
    if (await _storesLocally) {
      final exists = await _questionStore.contains(
        owner: _ownerEmail,
        resource: TableNames.gameSocialScenarios,
        id: id,
      );
      if (!exists) {
        throw StateError('Local social question not found.');
      }
      await _deleteLocalQuestion(
        resource: TableNames.gameSocialScenarios,
        id: id,
      );
      return;
    }
    try {
      await supabase.rpc(
        'delete_my_social_question',
        params: {'p_scenario_id': id},
      );
    } on PostgrestException catch (error) {
      if (error.code == '23503') {
        throw const GameQuestionHasAnswersException();
      }
      rethrow;
    }
  }

  Future<void> updateGrammarQuestion({
    required String id,
    required String question,
    required String answer,
    required String group,
    required int level,
    required List<String> options,
  }) async {
    await _updateQuestion(
      tableName: _grammarQuestionTable,
      id: id,
      question: question,
      answer: answer,
      group: group,
      level: level,
      extraValues: {
        'options': options.map((option) => option.trim()).join('_'),
      },
    );
  }

  Future<void> updateSentenceQuestion({
    required String id,
    required String question,
    required String answer,
    required String group,
    required int level,
  }) async {
    await _updateQuestion(
      tableName: _sentenceQuestionTable,
      id: id,
      question: question,
      answer: answer,
      group: group,
      level: level,
    );
  }

  Future<void> updateTranslationQuestion({
    required String id,
    required String question,
    required String answer,
    required String group,
    required int level,
  }) async {
    await _updateQuestion(
      tableName: _translationQuestionTable,
      id: id,
      question: question,
      answer: answer,
      group: group,
      level: level,
    );
  }

  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    required String questionBank,
  }) async {
    final userId = _questionUserId;
    if (userId == null) throw StateError('User must be signed in');
    final normalizedName = gameName.toLowerCase();
    if (normalizedName == 'social') {
      final localMode = await _storesLocally;
      final int completeQuestionCount;
      if (localMode) {
        completeQuestionCount =
            (await _localQuestions(TableNames.gameSocialScenarios)).where((
              row,
            ) {
              final choices = row['choices'] as List?;
              return GameQuestionRowRules.isPlayableAtLevel(row, level) &&
                  (choices?.length ?? 0) >= 3;
            }).length;
      } else {
        final result = await supabase.rpc(
          'count_playable_social_questions',
          params: {
            'p_level': level,
            'p_question_bank': questionBank == 'admin' ? 'admin' : 'mine',
          },
        );
        completeQuestionCount =
            tryParseIntValue(result) ??
            (throw const FormatException('Invalid social question count'));
      }
      return QuestionBankAvailability.forGame(
        gameName: gameName,
        questionCount: completeQuestionCount,
      );
    }
    final tableName = GameQuestionSourceRules.tableForGame(gameName);

    final localMode = await _storesLocally;
    final rows = localMode
        ? <dynamic>[]
        : await supabase.rpc(
                'get_question_bank_group_counts',
                params: {
                  'p_table_name': tableName,
                  'p_level': level,
                  'p_question_bank': questionBank == 'admin' ? 'admin' : 'mine',
                },
              )
              as List<dynamic>;
    final groupCounts = <String, int>{};
    for (final row in rows.cast<Map<String, dynamic>>()) {
      final group = parseStringValue(row['question_group']);
      if (!_groupMatchesGame(gameName, group)) continue;
      groupCounts[group] = tryParseIntValue(row['question_count']) ?? 0;
    }
    for (final row
        in localMode
            ? await _localQuestions(tableName)
            : const <Map<String, dynamic>>[]) {
      final localGroup = parseStringValue(row['group']);
      if (!GameQuestionRowRules.isPlayableAtLevel(
        row,
        level,
        gameName: gameName,
      )) {
        continue;
      }
      groupCounts[localGroup] = (groupCounts[localGroup] ?? 0) + 1;
    }
    final questionCount = groupCounts.values.fold<int>(
      0,
      (total, count) => total + count,
    );

    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: questionCount,
    );
  }

  Future<MyGameQuestionPage> fetchMyQuestions({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    if (_questionUserId == null) {
      throw StateError('User must be signed in');
    }
    final tableName = _questionTableForGame(gameName);
    final localMode = await _storesLocally;
    if (!localMode) {
      final page = await readQuestionPage(
        offset: offset,
        limit: limit,
        fetch: (pageOffset, pageLimit) async =>
            await supabase.rpc(
                  'get_my_questions_page',
                  params: {
                    'p_table_name': tableName,
                    'p_game_name': gameName,
                    'p_keyword': keyword.trim(),
                    'p_group': group,
                    'p_status': status,
                    'p_offset': pageOffset,
                    'p_limit': pageLimit,
                  },
                )
                as List<dynamic>,
      );
      return MyGameQuestionPage(
        questions: page.rows
            .map((row) => MyGameQuestion.fromJson(row))
            .toList(),
        totalCount: page.totalCount,
        hasMore: page.hasMore,
      );
    }
    return _localQuestionManagement(
      await _localQuestions(tableName),
      gameName: gameName,
      keyword: keyword,
      group: group,
      status: status,
      offset: offset,
      limit: limit,
    ).page;
  }

  MyGameQuestionManagementPage _localQuestionManagement(
    List<Map<String, dynamic>> rows, {
    required String gameName,
    required String keyword,
    required String? group,
    required String status,
    required int offset,
    required int limit,
    bool includeGroups = false,
  }) {
    final search = normalizeStringValue(keyword);
    final groups = <String>{};
    final questions = <MyGameQuestion>[];
    var count = 0;
    for (final row in rows) {
      final rowGroup = parseStringValue(row['group']);
      if (!_groupMatchesGame(gameName, rowGroup)) continue;
      if (includeGroups && rowGroup.isNotEmpty) groups.add(rowGroup);
      if (group != null && row['group'] != group) continue;
      if (!GameQuestionRowRules.matchesStatus(row['is_active'], status)) {
        continue;
      }
      if (search.isNotEmpty &&
          !normalizeStringValue(row['question']).contains(search) &&
          !normalizeStringValue(row['answer']).contains(search)) {
        continue;
      }
      if (count >= offset && questions.length < limit) {
        questions.add(MyGameQuestion.fromJson(row, groupField: 'group'));
      }
      count++;
    }
    return MyGameQuestionManagementPage(
      page: MyGameQuestionPage(
        questions: questions,
        totalCount: count,
        hasMore: offset + questions.length < count,
      ),
      groups: groups.toList()..sort(),
    );
  }

  /// Loads the first management page and its filter groups in one cloud RPC.
  /// Later pages use [fetchMyQuestions] so groups are not retransmitted.
  Future<MyGameQuestionManagementPage> fetchMyQuestionManagementPage({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    if (_questionUserId == null) {
      throw StateError('User must be signed in');
    }
    if (offset < 0 || limit < 1 || limit > 100) {
      throw ArgumentError('Invalid question page range');
    }
    if (await _storesLocally) {
      return _localQuestionManagement(
        await _localQuestions(_questionTableForGame(gameName)),
        gameName: gameName,
        keyword: keyword,
        group: group,
        status: status,
        offset: offset,
        limit: limit,
        includeGroups: true,
      );
    }

    final response = await supabase.rpc(
      'get_my_question_management_page',
      params: {
        'p_table_name': _questionTableForGame(gameName),
        'p_game_name': gameName,
        'p_keyword': keyword.trim(),
        'p_group': group,
        'p_status': status,
        'p_offset': offset,
        'p_limit': limit,
      },
    );
    if (response is! Map) {
      throw const FormatException('Invalid question management page');
    }
    final payload = Map<String, dynamic>.from(response);
    final rawRows = payload['rows'];
    final rawGroups = payload['groups'];
    if (rawRows is! List || rawGroups is! List) {
      throw const FormatException('Invalid question management page');
    }
    final rows = rawRows
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
    final reportedTotal = rows.isEmpty
        ? 0
        : tryParseIntValue(rows.first['total_count']);
    if (reportedTotal == null || reportedTotal < offset + rows.length) {
      throw const FormatException('Invalid question total count');
    }
    final groups =
        rawGroups
            .map(parseStringValue)
            .where(
              (value) => value.isNotEmpty && _groupMatchesGame(gameName, value),
            )
            .toSet()
            .toList()
          ..sort();
    return MyGameQuestionManagementPage(
      page: MyGameQuestionPage(
        questions: rows.map(MyGameQuestion.fromJson).toList(),
        totalCount: reportedTotal,
        hasMore: offset + rows.length < reportedTotal,
      ),
      groups: groups,
    );
  }

  Future<List<String>> fetchMyQuestionGroups({required String gameName}) async {
    if (_questionUserId == null) {
      throw StateError('User must be signed in');
    }
    if (await _storesLocally) {
      final groups =
          (await _localQuestions(_questionTableForGame(gameName)))
              .map((row) => parseStringValue(row['group']).trim())
              .where(
                (group) =>
                    group.isNotEmpty && _groupMatchesGame(gameName, group),
              )
              .toSet()
              .toList()
            ..sort();
      return groups;
    }
    final rows =
        await supabase.rpc(
              'get_question_bank_groups',
              params: {'p_table_name': _questionTableForGame(gameName)},
            )
            as List<dynamic>;
    final groups =
        rows
            .map(
              (row) => parseStringValue(
                (row as Map<String, dynamic>)['question_group'],
              ).trim(),
            )
            .where(
              (group) => group.isNotEmpty && _groupMatchesGame(gameName, group),
            )
            .toList()
          ..sort();
    return groups;
  }

  Future<GameQuestionHint?> fetchAdminQuestionHint({
    required String gameName,
    required String group,
  }) async {
    if (await _storesLocally) return null;
    final randomKey = Random.secure().nextDouble();
    final response = await supabase.rpc(
      'get_admin_question_hint',
      params: {
        'p_table_name': _questionTableForGame(gameName),
        'p_group': group,
        'p_random_key': randomKey,
      },
    );
    if (response == null) return null;
    if (response is! Map) {
      throw const FormatException('Invalid admin question hint');
    }
    final row = Map<String, dynamic>.from(response);
    return GameQuestionHint(
      question: parseStringValue(row['question']),
      answer: parseStringValue(row['answer']),
    );
  }

  Future<void> deleteMyQuestion({
    required String gameName,
    required String questionId,
  }) async {
    final userId = _questionUserId;
    if (userId == null) throw StateError('User must be signed in');
    final tableName = _questionTableForGame(gameName);
    if (await _storesLocally) {
      final exists = await _questionStore.contains(
        owner: _ownerEmail,
        resource: tableName,
        id: questionId,
      );
      if (!exists) {
        throw StateError('Local question not found.');
      }
      await _deleteLocalQuestion(resource: tableName, id: questionId);
      return;
    }
    late final List<Map<String, dynamic>> deletedRows;
    try {
      deletedRows = await supabase
          .from(_questionTableForGame(gameName))
          .delete()
          .eq(Fields.id, questionId)
          .eq('owner_id', userId)
          .select('id');
    } on PostgrestException catch (error) {
      if (error.code == '23503') {
        throw const GameQuestionHasAnswersException();
      }
      rethrow;
    }
    if (deletedRows.isEmpty) {
      throw StateError('Question was not deleted');
    }
  }

  Future<void> setMyQuestionActive({
    required String gameName,
    required String questionId,
    required bool isActive,
  }) async {
    final userId = _questionUserId;
    if (userId == null) throw StateError('User must be signed in');
    final tableName = _questionTableForGame(gameName);
    if (await _storesLocally) {
      final rows = await _localQuestions(tableName);
      final row = rows
          .where(
            (item) => parseOptionalStringValue(item[Fields.id]) == questionId,
          )
          .firstOrNull;
      if (row == null) {
        throw StateError('Local question not found.');
      }
      await _putLocalQuestion(
        resource: tableName,
        id: questionId,
        data: {...row, 'is_active': isActive},
        syncState: LocalSyncState.modifiedLocally,
      );
      return;
    }
    final updatedRows = await supabase
        .from(_questionTableForGame(gameName))
        .update({'is_active': isActive})
        .eq(Fields.id, questionId)
        .eq('owner_id', userId)
        .select('id');
    if (updatedRows.isEmpty) {
      throw StateError('Question status was not updated');
    }
  }

  String _questionTableForGame(String gameName) =>
      GameQuestionSourceRules.tableForGame(gameName);

  bool _groupMatchesGame(String gameName, String group) =>
      GameQuestionSourceRules.groupMatchesGame(gameName, group);

  Future<void> _insertQuestion(
    String tableName,
    Map<String, Object?> values,
  ) async {
    try {
      if (await _storesLocally) {
        if (await _hasLocalDuplicate(
          tableName: tableName,
          question: parseStringValue(values['question']),
          answer: parseStringValue(values['answer']),
          group: parseStringValue(values['group']),
        )) {
          throw const DuplicateGameQuestionException();
        }
        final id = const Uuid().v4();
        await _putLocalQuestion(
          resource: tableName,
          id: id,
          data: {
            Fields.id: id,
            ...values,
            'owner_id': _currentUserId,
            'is_active': true,
            'rand_key': Random.secure().nextDouble(),
            Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
          },
        );
        return;
      }
      await supabase.from(tableName).insert(values);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const DuplicateGameQuestionException();
      }
      rethrow;
    }
  }

  Future<void> _updateQuestion({
    required String tableName,
    required String id,
    required String question,
    required String answer,
    required String group,
    required int level,
    Map<String, Object?> extraValues = const {},
  }) async {
    final userId = _questionUserId;
    if (userId == null) throw StateError('User must be signed in');

    try {
      if (await _storesLocally) {
        final rows = await _localQuestions(tableName);
        final row = rows
            .where((item) => parseOptionalStringValue(item[Fields.id]) == id)
            .firstOrNull;
        if (row == null) {
          throw StateError('Local question not found.');
        }
        if (await _hasLocalDuplicate(
          tableName: tableName,
          question: question,
          answer: answer,
          group: group,
          excludingId: id,
        )) {
          throw const DuplicateGameQuestionException();
        }
        await _putLocalQuestion(
          resource: tableName,
          id: id,
          data: {
            ...row,
            'question': question.trim(),
            'answer': answer.trim(),
            'group': group.trim(),
            'level': level,
            ...extraValues,
          },
          syncState: LocalSyncState.modifiedLocally,
        );
        return;
      }
      await supabase
          .from(tableName)
          .update({
            'question': question.trim(),
            'answer': answer.trim(),
            'group': group.trim(),
            'level': level,
            ...extraValues,
          })
          .eq(Fields.id, id)
          .eq('owner_id', userId);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const DuplicateGameQuestionException();
      }
      rethrow;
    }
  }

  //------------------------- Grammar -------------------------
  Future<ModelGameGrammarQuestion> fetchGrammarQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_grammarQuestionTable))
          .where((row) => GameQuestionRowRules.isPlayableAtLevel(row, level))
          .toList();
      if (local.isNotEmpty) {
        final data = local[Random.secure().nextInt(local.length)];
        return ModelGameGrammarQuestion(
          questionId: parseStringValue(data[Fields.id]),
          question: parseStringValue(data['question']),
          correctAnswer: parseStringValue(data['answer']),
          type: parseStringValue(data['group']),
          options: parseStringValue(data['options']).split('_'),
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase.rpc(
      'get_grammar_question',
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }

    final data = result[0];
    return ModelGameGrammarQuestion(
      questionId: data[Fields.id],
      question: data['question'],
      correctAnswer: data['correct_answer'],
      type: data['type'],
      options: (data['options'] ?? '').split('_'),
    );
  }

  // 寫入使用者答題紀錄
  Future<void> submitGrammarAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameGrammarUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  //------------------------- Sentence -------------------------
  Future<ModelGameSentence> fetchSentenceQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_sentenceQuestionTable))
          .where((row) => GameQuestionRowRules.isPlayableAtLevel(row, level))
          .toList();
      if (local.isNotEmpty) {
        final data = local[Random.secure().nextInt(local.length)];
        final question = parseStringValue(data['question']);
        return ModelGameSentence(
          questionId: parseStringValue(data[Fields.id]),
          question: question,
          correctAnswer: parseStringValue(data['answer']),
          type: parseStringValue(data['group']),
          options: question.split('_'),
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase.rpc(
      'get_sentence_question',
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }
    final data = result[0];
    return ModelGameSentence(
      questionId: data[Fields.id],
      question: data['question'],
      correctAnswer: data['correct_answer'],
      type: data['type'],
      options: (data['question'] ?? '').split('_'),
    );
  }

  // 寫入使用者答題紀錄
  Future<void> submitSentenceAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameSentenceUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  //------------------------- Speaking -------------------------
  Future<ModelGameSpeaking> fetchSpeakingQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_sentenceQuestionTable))
          .where((row) => GameQuestionRowRules.isPlayableAtLevel(row, level))
          .toList();
      if (local.isNotEmpty) {
        final data = local[Random.secure().nextInt(local.length)];
        return ModelGameSpeaking(
          questionId: parseStringValue(data[Fields.id]),
          question: parseStringValue(data['question']),
          correctAnswer: parseStringValue(data['answer']),
          type: parseStringValue(data['group']),
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase.rpc(
      'get_speaking_question',
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }

    final data = result[0];
    return ModelGameSpeaking(
      questionId: data[Fields.id],
      question: data['question'],
      correctAnswer: data['correct_answer'],
      type: data['type'],
    );
  }

  // 寫入使用者答題紀錄
  Future<void> submitSpeakingAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameSpeakingUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  //------------------------- Social -------------------------
  Future<ModelGameSocial> fetchSocialQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(TableNames.gameSocialScenarios))
          .where((row) => GameQuestionRowRules.isPlayableAtLevel(row, level))
          .toList();
      if (local.isNotEmpty) {
        final data = local[Random.secure().nextInt(local.length)];
        final choices =
            (data['choices'] as List? ?? const [])
                .map((raw) => Map<String, dynamic>.from(raw as Map))
                .toList()
              ..sort(
                (a, b) => (tryParseIntValue(b['score']) ?? 0).compareTo(
                  tryParseIntValue(a['score']) ?? 0,
                ),
              );
        if (choices.length >= 3) {
          final shuffled = choices.take(3).toList()..shuffle();
          return ModelGameSocial(
            id: parseStringValue(data[Fields.id]),
            scene: parseStringValue(data['scene']),
            correctAnswer: parseStringValue(choices.first['option_text']),
            options: shuffled
                .map((choice) => parseStringValue(choice['option_text']))
                .toList(),
            scores: shuffled
                .map((choice) => tryParseIntValue(choice['score']) ?? 0)
                .toList(),
          );
        }
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase.rpc(
      'get_social_with_options',
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }

    final data = result[0];
    Map tmpMap = {
      data['answer1']: data['score1'],
      data['answer2']: data['score2'],
      data['answer3']: data['score3'],
    };
    List<String> options = [data['answer1'], data['answer2'], data['answer3']]
      ..shuffle();
    List<int> scores = [
      tmpMap[options[0]],
      tmpMap[options[1]],
      tmpMap[options[2]],
    ];
    return ModelGameSocial(
      id: data[Fields.id],
      scene: data['scene'],
      correctAnswer: data['answer1'],
      options: options,
      scores: scores,
    );
  }

  // 寫入使用者答題紀錄
  Future<void> submitSocialAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameSocialUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  //------------------------- Mario Translation -------------------------
  Future<ModelGameMarioTranslation> fetchMarioTranslationQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_translationQuestionTable))
          .where((row) => GameQuestionRowRules.isPlayableAtLevel(row, level))
          .toList();
      if (local.length >= 3) {
        local.shuffle();
        final data = local.first;
        return ModelGameMarioTranslation(
          questionId: parseStringValue(data[Fields.id]),
          question: parseStringValue(data['question']),
          correctAnswer: parseStringValue(data['answer']),
          options:
              local
                  .take(3)
                  .map((row) => parseStringValue(row['answer']))
                  .toList()
                ..shuffle(),
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase
        .rpc(
          'get_translation_with_options',
          params: {
            'user_name': userName,
            'p_level': level,
            'p_question_bank': questionBank,
          },
        )
        .timeout(const Duration(seconds: 15));

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }

    final data = result[0];

    return ModelGameMarioTranslation(
      questionId: data[Fields.id],
      question: data['question'],
      correctAnswer: data['correct_answer'],
      options: [data['correct_answer'], data['wrong1'], data['wrong2']]
        ..shuffle(),
    );
  }

  //------------------------- Translation -------------------------
  @override
  Future<ModelGameTranslation> fetchTranslationQuestion(
    String userName,
    int level,
    String gameName, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_translationQuestionTable))
          .where(
            (row) => GameQuestionRowRules.isPlayableAtLevel(
              row,
              level,
              gameName: gameName,
            ),
          )
          .toList();
      if (local.length >= 3) {
        local.shuffle();
        final data = local.first;
        return ModelGameTranslation(
          questionId: parseStringValue(data[Fields.id]),
          question: parseStringValue(data['question']),
          group: parseStringValue(data['group']),
          correctAnswer: parseStringValue(data['answer']),
          options:
              local
                  .take(3)
                  .map((row) => parseStringValue(row['answer']))
                  .toList()
                ..shuffle(),
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final functionName = GameQuestionSourceRules.translationRpc(gameName);

    final result = await supabase.rpc(
      functionName,
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }

    final data = result[0];

    return ModelGameTranslation(
      questionId: data[Fields.id],
      question: data['question'],
      group: data['group'],
      correctAnswer: data['correct_answer'],
      options: [
        data['correct_answer'],
        data['wrong1'] ?? '',
        data['wrong2'] ?? '',
      ]..shuffle(),
    );
  }

  @override
  Future<Set<String>> getSynonyms(String question) async {
    if (await _storesLocally) return const <String>{};
    final response = await supabase
        .from(TableNames.gameTranslationSynonyms)
        .select('answer')
        .eq('question', question.toLowerCase());

    return response
        .map((row) => parseStringValue(row['answer']).toLowerCase())
        .where((answer) => answer.isNotEmpty)
        .toSet();
  }

  // 寫入使用者答題紀錄
  @override
  Future<void> submitTranslationAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameTranslationUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }

  //------------------------- Word Search -------------------------
  Future<ModelGameWordSearch> fetchWordSearchQuestion(
    String userName,
    int level, {
    String questionBank = 'admin',
  }) async {
    final localMode = await _storesLocally;
    if (questionBank == 'my' || localMode) {
      final local = (await _localQuestions(_translationQuestionTable))
          .where(
            (row) => GameQuestionRowRules.isPlayableAtLevel(
              row,
              level,
              gameName: 'Word Searching',
            ),
          )
          .toList();
      if (local.isNotEmpty) {
        final data = local[Random.secure().nextInt(local.length)];
        return ModelGameWordSearch(
          questionId: parseStringValue(data[Fields.id]),
          question: parseStringValue(data['question']),
          found: false,
        );
      }
    }
    if (localMode) throw StateError('local_question_bank_empty');
    final result = await supabase.rpc(
      'get_next_word_question',
      params: {
        'user_name': userName,
        'p_level': level,
        'p_question_bank': questionBank,
      },
    );

    if (result == null || result.isEmpty) {
      throw Exception("No data returned");
    }
    final data = result[0];
    return ModelGameWordSearch(
      questionId: data[Fields.id],
      question: data['question'],
      found: false,
    );
  }

  // 寫入使用者答題紀錄
  Future<void> submitWordSearchAnswer({
    required String userName,
    required String questionId,
    required String answer,
    required bool isRightAnswer,
  }) async {
    await _insertAnswer(TableNames.gameWordSearchUser, {
      'owner_id': _currentUserId,
      'user': userName,
      'question_id': questionId,
      'answer': answer,
      'is_right': isRightAnswer,
      Fields.createdAt: DateTime.now().toUtc().toIso8601String(),
    });
  }
}

class GameProgressWindow {
  const GameProgressWindow({
    required this.rows,
    required this.highestPassedLevel,
    required this.nextDate,
  });

  final List<ModelGameUser> rows;
  final int highestPassedLevel;
  final DateTime? nextDate;
}
