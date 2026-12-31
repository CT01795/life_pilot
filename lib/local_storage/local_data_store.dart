import 'package:sembast/sembast.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:life_pilot/local_storage/local_database_factory.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/local_storage/repository_local_offline_record_index.dart';
import 'package:life_pilot/local_storage/model_offline_memory_search.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/extension.dart'
    show CalendarRepeatRuleExtension;
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';

enum DataStorageLocation { cloud, local }

enum LocalSyncState { localOnly, movedFromCloud, modifiedLocally }

class LocalDataStore {
  Future<List?> readDeviceHolidayYear(String language, int year) async {
    final row = await _settings
        .record('public_holiday:$language:$year')
        .get(await _db);
    return row?['items'] as List?;
  }

  Future<void> writeDeviceHolidayYear(
    String language,
    int year,
    List<Map<String, Object?>> items,
  ) async {
    await _settings.record('public_holiday:$language:$year').put(await _db, {
      'items': items,
    });
  }

  LocalDataStore._();

  /// Uses an isolated, already-open database without changing the singleton.
  LocalDataStore.withDatabase(Database database)
    : _databaseFuture = Future<Database>.value(database);

  static final LocalDataStore instance = LocalDataStore._();
  static final _records = stringMapStoreFactory.store('records');
  static final _settings = stringMapStoreFactory.store('settings');
  static final _offlineProfiles = stringMapStoreFactory.store(
    'offline_profiles',
  );
  Future<Database>? _databaseFuture;
  final Map<String, Future<List<Map<String, dynamic>>>> _listCache = {};
  final _scopedLists = <String, (Object, Future<List<Map<String, dynamic>>>)>{};
  final Map<String, bool> _createAllowed = {};
  final Map<String, bool> _deleteAllowed = {};
  final Map<String, bool Function()> _writeChecks = {};

  void setWriteCheck(String owner, bool Function() check) {
    _writeChecks[owner.toLowerCase()] = check;
  }

  void setDeleteAllowed(String owner, bool allowed) {
    _deleteAllowed[owner.toLowerCase()] = allowed;
  }

  void _assertDeleteAllowed(String owner) {
    if (_deleteAllowed[owner.toLowerCase()] == false) {
      throw StateError('LIFE_PILOT_QUOTA_CONFIGURATION_MISSING');
    }
  }

  void setCreateAllowed(String owner, bool allowed) {
    _createAllowed[owner.toLowerCase()] = allowed;
  }

  void clearCreatePermission(String owner) {
    _createAllowed.remove(owner.toLowerCase());
    _deleteAllowed.remove(owner.toLowerCase());
    _writeChecks.remove(owner.toLowerCase());
  }

  Future<Database> get _db async {
    final opening = _databaseFuture ??= openLifePilotLocalDatabase();
    try {
      return await opening.timeout(const Duration(seconds: 10));
    } catch (_) {
      if (identical(_databaseFuture, opening)) _databaseFuture = null;
      rethrow;
    }
  }

  String _recordKey(String owner, String resource, String id) =>
      '${owner.toLowerCase()}::$resource::$id';

  String _resourceCacheKey(String owner, String resource) =>
      '${owner.toLowerCase()}::$resource';

  String _countKey(String owner, String resource) =>
      '${owner.toLowerCase()}::record_count::$resource';

  String _detailScopeKey(String owner, String resource, Map? data) {
    final accountId = parseStringValue(data?['account_id']);
    final type = parseStringValue(data?['type']).toLowerCase();
    return '${owner.toLowerCase()}::ledger_scope::$resource::$accountId::$type';
  }

  String _defaultAccountKey(String owner, String resource) =>
      '${owner.toLowerCase()}::default_account::$resource';

  String _calendarWindowKey(String owner, String resource) =>
      '${owner.toLowerCase()}::calendar_window::$resource';

  String _eventDateIndexKey(String owner, String resource) =>
      '${owner.toLowerCase()}::event_date_index::$resource';

  bool _isLedgerDetailResource(String resource) =>
      resource == 'accounting_detail' || resource == 'point_record_detail';

  bool _isLedgerAccountResource(String resource) =>
      resource == 'accounting_account' || resource == 'point_record_account';

  bool _isIndexedEventResource(String resource) =>
      resource == 'calendar_events' || resource == 'memory_trace';

  Future<void> _adjustEventDateIndex(
    DatabaseClient database,
    String owner,
    String resource,
    String id,
    Map? data,
    bool add,
  ) async {
    if (!_isIndexedEventResource(resource) || data == null) return;
    final record = _settings.record(_eventDateIndexKey(owner, resource));
    final cached = await record.get(database);
    if (cached?['version'] != 2 ||
        cached?['entries'] is! List ||
        cached?['undated_ids'] is! List) {
      return;
    }
    final entries = (cached!['entries'] as List)
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .where((entry) => parseStringValue(entry['id']) != id)
        .toList();
    final undatedIds = (cached['undated_ids'] as List)
        .map(parseStringValue)
        .where((value) => value.isNotEmpty && value != id)
        .toList();
    if (add) {
      final date = tryParseDateTimeValue(data['start_date']);
      if (date != null) {
        entries.add({'id': id, 'date': date.toUtc().toIso8601String()});
      } else {
        undatedIds.add(id);
      }
    }
    entries.sort((left, right) {
      final byDate = parseStringValue(
        left['date'],
      ).compareTo(parseStringValue(right['date']));
      return byDate != 0
          ? byDate
          : parseStringValue(
              left['id'],
            ).compareTo(parseStringValue(right['id']));
    });
    await record.put(database, {
      'version': 2,
      'entries': entries,
      'undated_ids': undatedIds,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<Map<String, Object?>> _eventDateIndex(
    Database database,
    String owner,
    String resource,
  ) async {
    final key = _eventDateIndexKey(owner, resource);
    final cached = await _settings.record(key).get(database);
    if (cached?['version'] == 2 &&
        cached?['entries'] is List &&
        cached?['undated_ids'] is List) {
      return Map<String, Object?>.from(cached!);
    }
    return database.transaction((transaction) async {
      final existing = await _settings.record(key).get(transaction);
      if (existing?['version'] == 2 &&
          existing?['entries'] is List &&
          existing?['undated_ids'] is List) {
        return Map<String, Object?>.from(existing!);
      }
      final snapshots = await _records.find(
        transaction,
        finder: Finder(
          filter: Filter.and([
            Filter.equals('owner', owner.toLowerCase()),
            Filter.equals('resource', resource),
          ]),
        ),
      );
      final entries = <Map<String, dynamic>>[];
      final undatedIds = <String>[];
      for (final snapshot in snapshots) {
        final data = snapshot.value['data'];
        if (data is! Map) continue;
        final id = parseStringValue(snapshot.value['id']);
        final date = tryParseDateTimeValue(data['start_date']);
        if (date == null) {
          undatedIds.add(id);
        } else {
          entries.add({'id': id, 'date': date.toUtc().toIso8601String()});
        }
      }
      entries.sort((left, right) {
        final byDate = parseStringValue(
          left['date'],
        ).compareTo(parseStringValue(right['date']));
        return byDate != 0
            ? byDate
            : parseStringValue(
                left['id'],
              ).compareTo(parseStringValue(right['id']));
      });
      final built = <String, Object?>{
        'version': 2,
        'entries': entries,
        'undated_ids': undatedIds,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await _settings.record(key).put(transaction, built);
      return built;
    });
  }

  Future<void> _adjustDetailScope(
    DatabaseClient database,
    String owner,
    String resource,
    String id,
    Map? data,
    bool add,
  ) async {
    if (!_isLedgerDetailResource(resource) || data == null) return;
    final key = _detailScopeKey(owner, resource, data);
    final record = _settings.record(key);
    final cached = await record.get(database);
    if (cached?['ids'] is! List) return;
    final ids = (cached!['ids'] as List)
        .map(parseStringValue)
        .where((value) => value.isNotEmpty && value != id)
        .toList();
    if (add) ids.add(id);
    await record.put(database, {
      'ids': ids,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  bool _calendarMatches(
    Map data,
    DateTime start,
    DateTime end, {
    bool includeCompleted = false,
  }) {
    if (!includeCompleted && data['is_completed'] == true) return false;
    final eventStart = tryParseDateTimeValue(data['start_date'], toLocal: true);
    if (eventStart == null || !eventStart.isBefore(end)) return false;
    final eventEnd = tryParseDateTimeValue(data['end_date'], toLocal: true);
    return !(eventEnd ?? eventStart).isBefore(start);
  }

  Future<void> _adjustCalendarWindow(
    DatabaseClient database,
    String owner,
    String resource,
    String id,
    Map? data,
    bool add,
  ) async {
    if (resource != 'calendar_events' || data == null) return;
    final record = _settings.record(_calendarWindowKey(owner, resource));
    final cached = await record.get(database);
    if (cached?['ids'] is! List) return;
    final start = tryParseDateTimeValue(cached?['start'], toLocal: true);
    final end = tryParseDateTimeValue(cached?['end'], toLocal: true);
    if (start == null || end == null) return;
    final ids = (cached!['ids'] as List)
        .map(parseStringValue)
        .where((value) => value.isNotEmpty && value != id)
        .toList();
    if (add && _calendarMatches(data, start, end)) ids.add(id);
    await record.put(database, {
      ...cached,
      'ids': ids,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> _seedDefaultAccount(
    DatabaseClient database,
    String owner,
    String resource,
    String id,
    Map? data,
  ) async {
    if (!_isLedgerAccountResource(resource) || data?['is_valid'] != true) {
      return;
    }
    final record = _settings.record(_defaultAccountKey(owner, resource));
    if (await record.get(database) == null) {
      await record.put(database, {
        'id': id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  num _ledgerValue(String resource, Object? value) =>
      resource == 'point_record_detail'
      ? parseIntValue(value)
      : parseNumValue(value);

  String? _ledgerTotalKey(String owner, String resource, Map? data) {
    if (!_isLedgerDetailResource(resource) || data == null) return null;
    final accountId = parseStringValue(data['account_id']);
    if (accountId.isEmpty) return null;
    final currency = resource == 'accounting_detail'
        ? parseStringValue(data['currency'])
        : '';
    return '${owner.toLowerCase()}::ledger_total::$resource::$accountId::$currency';
  }

  String? _ledgerStatisticsKey(String owner, String resource, Map? data) {
    if (!_isLedgerDetailResource(resource) || data == null) return null;
    final accountId = parseStringValue(data['account_id']);
    if (accountId.isEmpty) return null;
    final currency = resource == 'accounting_detail'
        ? data['_all_currencies'] == true
              ? '*'
              : parseStringValue(data['currency'])
        : '';
    return '${owner.toLowerCase()}::ledger_statistics::$resource::$accountId::$currency';
  }

  String _dayToken(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String? _ledgerDayKey(String owner, String resource, Map? data) {
    if (!_isLedgerDetailResource(resource) || data == null) return null;
    final accountId = parseStringValue(data['account_id']);
    final date = tryParseDateTimeValue(data['date'], toLocal: true);
    if (accountId.isEmpty || date == null) return null;
    final currency = resource == 'accounting_detail'
        ? parseStringValue(data['currency'])
        : '';
    return '${owner.toLowerCase()}::ledger_day::$resource::$accountId::$currency::${_dayToken(date)}';
  }

  Future<void> _adjustLedgerDay(
    DatabaseClient database,
    String owner,
    String resource,
    String id,
    Map? data,
    num direction,
  ) async {
    final key = _ledgerDayKey(owner, resource, data);
    if (key == null) return;
    final record = _settings.record(key);
    final cached = await record.get(database);
    final current = tryParseNumValue(cached?['value']);
    if (current == null || cached?['entries'] is! List) return;
    final entries = (cached!['entries'] as List)
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .where((entry) => entry['id'] != id)
        .toList();
    if (direction > 0) {
      entries.add({'id': id, 'date': parseStringValue(data?['date'])});
      entries.sort((left, right) {
        final byDate = parseStringValue(
          right['date'],
        ).compareTo(parseStringValue(left['date']));
        return byDate != 0
            ? byDate
            : parseStringValue(
                left['id'],
              ).compareTo(parseStringValue(right['id']));
      });
    }
    await record.put(database, {
      'value': current + _ledgerValue(resource, data?['value']) * direction,
      'entries': entries,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> _adjustLedgerTotal(
    DatabaseClient database,
    String owner,
    String resource,
    Map? data,
    num direction,
  ) async {
    final key = _ledgerTotalKey(owner, resource, data);
    if (key == null) return;
    final record = _settings.record(key);
    final cached = await record.get(database);
    final current = tryParseNumValue(cached?['value']);
    if (current == null) return;
    await record.put(database, {
      'value': current + _ledgerValue(resource, data?['value']) * direction,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> _adjustLedgerStatistics(
    DatabaseClient database,
    String owner,
    String resource,
    Map? data,
    int direction,
  ) async {
    if (data == null) return;
    final scopes = <Map>{
      data,
      if (resource == 'accounting_detail') {...data, '_all_currencies': true},
    };
    for (final scope in scopes) {
      final key = _ledgerStatisticsKey(owner, resource, scope);
      if (key == null) continue;
      final record = _settings.record(key);
      final cached = await record.get(database);
      if (cached?['version'] != 1 || cached?['days'] is! Map) continue;
      final days = Map<String, dynamic>.from(cached!['days'] as Map);
      final date = tryParseDateTimeValue(data['date'], toLocal: true);
      if (date != null) {
        final token = _dayToken(date);
        final previous = days[token] is Map
            ? Map<String, dynamic>.from(days[token] as Map)
            : <String, dynamic>{};
        final count = parseIntValue(previous['count']) + direction;
        if (count <= 0) {
          days.remove(token);
        } else {
          days[token] = {
            'count': count,
            'value':
                parseNumValue(previous['value']) +
                _ledgerValue(resource, data['value']) * direction,
          };
        }
      }
      await record.put(database, {
        'version': 1,
        'total':
            parseNumValue(cached['total']) +
            _ledgerValue(resource, data['value']) * direction,
        'days': days,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Future<void> _setCount(
    DatabaseClient database,
    String owner,
    String resource,
    int value,
  ) => _settings.record(_countKey(owner, resource)).put(database, {
    'value': value < 0 ? 0 : value,
    'updated_at': DateTime.now().toUtc().toIso8601String(),
  });

  Future<int?> _cachedCount(
    DatabaseClient database,
    String owner,
    String resource,
  ) async {
    final row = await _settings
        .record(_countKey(owner, resource))
        .get(database);
    return tryParseIntValue(row?['value']);
  }

  Future<void> _adjustCount(
    DatabaseClient database,
    String owner,
    String resource,
    int delta,
  ) async {
    final cached = await _cachedCount(database, owner, resource);
    if (cached == null) return;
    await _setCount(database, owner, resource, cached + delta);
  }

  final _questionRevisions = <(String, String), int>{};
  final _ownerQuestionRevisions = <String, int>{};
  int _questionRevision = 0;
  int questionBankRevision(String owner, String resource) =>
      _questionRevisions[(owner.toLowerCase(), resource)] ??
      _ownerQuestionRevisions[owner.toLowerCase()] ??
      0;

  static const _indexedQuestionBanks = {
    TableNames.gameSocialScenarios,
    GameQuestionSourceRules.grammarTable,
    GameQuestionSourceRules.sentenceTable,
    GameQuestionSourceRules.translationTable,
  };
  final _calendarRevisions = <String, int>{};
  int calendarRevision(String owner) =>
      _calendarRevisions[owner.toLowerCase()] ?? 0;
  int _ledgerDetailRevision = 0;
  final _ledgerDetailRevisions = <(String, String), int>{};
  final _ownerLedgerDetailRevisions = <String, int>{};

  int ledgerDetailRevision(String owner, String resource) {
    final account = owner.toLowerCase();
    return _ledgerDetailRevisions[(account, resource)] ??
        _ownerLedgerDetailRevisions[account] ??
        0;
  }

  void _invalidateResource(String owner, String resource) {
    if (_isLedgerDetailResource(resource)) {
      _ledgerDetailRevisions[(owner.toLowerCase(), resource)] =
          ++_ledgerDetailRevision;
    }
    if (_indexedQuestionBanks.contains(resource)) {
      _questionRevisions[(owner.toLowerCase(), resource)] = ++_questionRevision;
    }
    if (resource == 'calendar_events') {
      _calendarRevisions.update(
        owner.toLowerCase(),
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    _listCache.remove(_resourceCacheKey(owner, resource));
    _scopedLists.remove(_resourceCacheKey(owner, resource));
  }

  void _invalidateOwner(String owner) {
    _ledgerDetailRevisions.removeWhere(
      (key, _) => key.$1 == owner.toLowerCase(),
    );
    _ownerLedgerDetailRevisions[owner.toLowerCase()] = ++_ledgerDetailRevision;
    _questionRevisions.removeWhere((key, _) => key.$1 == owner.toLowerCase());
    _ownerQuestionRevisions[owner.toLowerCase()] = ++_questionRevision;
    _calendarRevisions.update(
      owner.toLowerCase(),
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    final prefix = '${owner.toLowerCase()}::';
    _listCache.removeWhere((key, _) => key.startsWith(prefix));
    _scopedLists.removeWhere((key, _) => key.startsWith(prefix));
  }

  Future<DataStorageLocation?> preferredLocation(String owner) async {
    final value = await _settings
        .record('${owner.toLowerCase()}::preferred_location')
        .get(await _db);
    return _storedLocation(value);
  }

  Future<List<Map<String, Object?>>> localOfflineProfileRows() async =>
      (await _db).transaction((txn) async {
        final profiles = (await _offlineProfiles.find(txn))
            .where(
              (row) =>
                  row.value['version'] == 1 && row.value['account'] == row.key,
            )
            .toList();
        if (profiles.isEmpty) return const [];
        final locations = await _settings
            .records([
              for (final profile in profiles)
                '${profile.key}::preferred_location',
            ])
            .get(txn);
        return [
          for (var i = 0; i < profiles.length; i++)
            if (_storedLocation(locations[i]) == DataStorageLocation.local ||
                (OfflineProfile.decodeModules(
                      profiles[i].value['offline_modules'],
                    ).containsKey(OfflineProfile.familyHandbookOnly) &&
                    OfflineProfile.decodeModules(
                      profiles[i].value['offline_modules'],
                    ).containsKey(OfflineProfile.familyHandbook)))
              profiles[i].value,
        ];
      });

  Future<Map<String, Object?>?> offlineProfileRow(String account) async =>
      _offlineProfiles.record(account).get(await _db);

  Future<bool> offlineRequiresOnlineSignIn() async => await _settings
      .record('offline_requires_online_sign_in')
      .exists(await _db);

  Future<void> setOfflineRequiresOnlineSignIn(bool required) async {
    final record = _settings.record('offline_requires_online_sign_in');
    final db = await _db;
    if (required) {
      await record.put(db, {'required': true});
    } else {
      await record.delete(db);
    }
  }

  Future<void> replaceOfflineProfile(
    String account,
    Map<String, Object?> value, {
    required bool Function() isCurrent,
  }) async {
    await (await _db).transaction((txn) async {
      if (!isCurrent()) throw StateError('offline_identity_changed');
      final record = _offlineProfiles.record(account);
      final previous = await record.get(txn);
      if (previous != null && previous['user_id'] != value['user_id']) {
        throw StateError('offline_identity_changed');
      }
      if (!isCurrent()) throw StateError('offline_identity_changed');
      await record.put(txn, value);
    });
  }

  Future<void> removeOfflineProfile(
    String account, {
    String? credentialId,
  }) async {
    await (await _db).transaction((txn) async {
      final record = _offlineProfiles.record(account);
      final previous = await record.get(txn);
      if (previous != null &&
          (credentialId == null || previous['salt'] == credentialId)) {
        await record.put(txn, {
          'user_id': previous['user_id'],
          'revoked': true,
        });
      }
    });
  }

  Future<void> renewOfflineProfile(
    String account,
    String userId, {
    required DateTime verifiedAt,
    required DateTime? expiresAt,
    required bool Function() isCurrent,
    Map<String, String?> modules = const {},
  }) async {
    await (await _db).transaction((txn) async {
      final record = _offlineProfiles.record(account);
      final previous = await record.get(txn);
      if (previous == null ||
          previous['version'] != 1 ||
          previous['user_id'] != userId ||
          !isCurrent()) {
        return;
      }
      await record.put(txn, {
        ...previous,
        'verified_at': verifiedAt.toIso8601String(),
        'expires_at': expiresAt?.toUtc().toIso8601String(),
        'offline_modules': modules,
      });
    });
  }

  Future<bool> updateOfflinePinAttempts(
    String account, {
    required Map<String, Object?> expected,
    required bool matched,
    required int limit,
    required DateTime now,
    required Duration lockout,
  }) async => (await _db).transaction((txn) async {
    final record = _offlineProfiles.record(account);
    final current = await record.get(txn);
    if (current == null ||
        current['salt'] != expected['salt'] ||
        current['proof'] != expected['proof']) {
      return false;
    }
    final previousUntil = DateTime.tryParse(
      '${current['blocked_until'] ?? ''}',
    );
    if (previousUntil != null && now.isBefore(previousUntil)) return false;
    final oldCount = previousUntil != null
        ? 0
        : (current['failure_count'] as int? ?? 0);
    final failures = matched ? 0 : oldCount + 1;
    await record.put(txn, {
      ...current,
      'failure_count': failures,
      'blocked_until': failures >= limit
          ? now.add(lockout).toUtc().toIso8601String()
          : null,
    });
    return true;
  });

  DataStorageLocation? _storedLocation(Map<String, Object?>? value) {
    final name = parseOptionalStringValue(value?['value']);
    for (final location in DataStorageLocation.values) {
      if (location.name == name) return location;
    }
    return null;
  }

  /// The existence check and write must share one transaction, including on web.
  Future<DataStorageLocation> initializePreferredLocation(
    String owner,
    DataStorageLocation fallback, {
    required bool Function() isCurrent,
  }) async {
    final db = await _db;
    return db.transaction((transaction) async {
      final record = _settings.record(
        '${owner.toLowerCase()}::preferred_location',
      );
      final existing = _storedLocation(await record.get(transaction));
      if (existing != null) return existing;
      if (isCurrent()) {
        await record.put(transaction, {
          'value': fallback.name,
          'updated_at': DateTime.now().toIso8601String(),
        });
      }
      return fallback;
    });
  }

  Future<bool> hasSeenStorageSetupGuide(String owner) async =>
      (await _settings
          .record('${owner.toLowerCase()}::storage_setup_guide_v1')
          .get(await _db))?['seen'] ==
      true;

  Future<void> markStorageSetupGuideSeen(String owner) async {
    await _settings
        .record('${owner.toLowerCase()}::storage_setup_guide_v1')
        .put(await _db, {'seen': true});
  }

  Future<void> setPreferredLocation(
    String owner,
    DataStorageLocation location, {
    bool Function()? isCurrent,
  }) async {
    final db = await _db;
    await db.transaction((transaction) async {
      if (isCurrent?.call() == false) return;
      await _settings.record('${owner.toLowerCase()}::preferred_location').put(
        transaction,
        {
          'value': location.name,
          'updated_at': DateTime.now().toIso8601String(),
        },
      );
    });
  }

  Future<void> put({
    required String owner,
    required String resource,
    required String id,
    required Map<String, Object?> data,
    LocalSyncState syncState = LocalSyncState.localOnly,
    String? originalCloudId,
  }) => _put(
    owner: owner,
    resource: resource,
    id: id,
    data: data,
    syncState: syncState,
    originalCloudId: originalCloudId,
  );

  Future<void> updateExistingMemory({
    required String owner,
    required String id,
    required Map<String, Object?> data,
  }) => _put(
    owner: owner,
    resource: TableNames.memoryTrace,
    id: id,
    data: data,
    syncState: LocalSyncState.modifiedLocally,
    expectedExisting: true,
  );

  /// Commit a submitted group together and invalidate the ledger once.
  Future<void> insertLedgerDetails({
    required String owner,
    required String resource,
    required List<Map<String, Object?>> rows,
    required void Function() assertCurrent,
  }) async {
    if (!_isLedgerDetailResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    if (rows.isEmpty) return;
    final database = await _db;
    await database.transaction((transaction) async {
      final storage = await _settings
          .record('${owner.toLowerCase()}::preferred_location')
          .get(transaction);
      if (_storedLocation(storage) != DataStorageLocation.local) {
        throw StateError('Ledger storage location changed');
      }
      for (final row in rows) {
        assertCurrent();
        final id = parseStringValue(row[Fields.id]);
        if (id.isEmpty) throw ArgumentError('Ledger detail requires an ID');
        await _putInTransaction(
          transaction,
          owner: owner,
          resource: resource,
          id: id,
          data: row,
          syncState: LocalSyncState.localOnly,
          expectedExisting: false,
          assertActive: assertCurrent,
        );
      }
      assertCurrent();
    });
    _invalidateResource(owner, resource);
  }

  Future<bool> insertMemoryIfAbsent({
    required String owner,
    required String id,
    required Map<String, Object?> data,
    required void Function() assertCurrent,
  }) async {
    const resource = TableNames.memoryTrace;
    final database = await _db;
    final inserted = await database.transaction((txn) async {
      assertCurrent();
      _assertDeleteAllowed(owner);
      if (await _records.record(_recordKey(owner, resource, id)).get(txn) !=
          null) {
        return false;
      }
      await _putInTransaction(
        txn,
        owner: owner,
        resource: resource,
        id: id,
        data: data,
        syncState: LocalSyncState.localOnly,
        assertActive: assertCurrent,
        expectedExisting: false,
      );
      return true;
    });
    if (inserted) _invalidateResource(owner, resource);
    return inserted;
  }

  Future<void> putNewLedgerAccount({
    required String owner,
    required String resource,
    required String id,
    required Map<String, Object?> data,
  }) {
    if (!_isLedgerAccountResource(resource)) {
      throw ArgumentError.value(resource);
    }
    return _put(
      owner: owner,
      resource: resource,
      id: id,
      data: data,
      syncState: LocalSyncState.localOnly,
      validateNewLedger: true,
      expectedExisting: false,
    );
  }

  Future<CalendarCompletionStatus> completeCalendarOnce({
    required String owner,
    required String id,
    required void Function() assertCurrent,
  }) async {
    const resource = TableNames.calendarEvents;
    final database = await _db;
    final status = await database.transaction((txn) async {
      assertCurrent();
      _assertDeleteAllowed(owner);
      final previous = await _records
          .record(_recordKey(owner, resource, id))
          .get(txn);
      final data = previous?['data'];
      if (data is! Map) return CalendarCompletionStatus.notFound;
      if (data['is_completed'] == true) {
        return CalendarCompletionStatus.alreadyCompleted;
      }
      await _putInTransaction(
        txn,
        owner: owner,
        resource: resource,
        id: id,
        data: {...Map<String, Object?>.from(data), 'is_completed': true},
        syncState: LocalSyncState.modifiedLocally,
        originalCloudId: previous?['original_cloud_id'] as String?,
        assertActive: assertCurrent,
        expectedExisting: true,
      );
      return CalendarCompletionStatus.completedNow;
    });
    if (status == CalendarCompletionStatus.completedNow) {
      _invalidateResource(owner, resource);
    }
    return status;
  }

  Future<bool> advanceCalendarRecurrence({
    required String owner,
    required String id,
    required Map<String, Object?>? Function(Map<String, dynamic>) buildNext,
    required void Function() assertCurrent,
  }) async {
    const resource = TableNames.calendarEvents;
    final database = await _db;
    final saved = await database.transaction((txn) async {
      assertCurrent();
      _assertDeleteAllowed(owner);
      final previous = await _records
          .record(_recordKey(owner, resource, id))
          .get(txn);
      final data = previous?['data'];
      if (data is! Map) return false;
      final row = Map<String, dynamic>.from(data);
      final next = buildNext(row);
      if (next == null) return false;
      await _putInTransaction(
        txn,
        owner: owner,
        resource: resource,
        id: next[Fields.id] as String,
        data: next,
        syncState: LocalSyncState.localOnly,
        assertActive: assertCurrent,
        expectedExisting: false,
      );
      await _putInTransaction(
        txn,
        owner: owner,
        resource: resource,
        id: id,
        data: {...row, 'repeat_options': CalendarRepeatRule.once.key},
        syncState: LocalSyncState.modifiedLocally,
        originalCloudId: previous?['original_cloud_id'] as String?,
        assertActive: assertCurrent,
        expectedExisting: true,
      );
      assertCurrent();
      return true;
    });
    if (saved) _invalidateResource(owner, resource);
    return saved;
  }

  Future<void> updateCalendarReminders({
    required String owner,
    required String id,
    required CalendarReminderSettings settings,
    required void Function() assertCurrent,
    OfflineProfile? offlineProfile,
  }) => _updateCalendarFields(
    owner: owner,
    id: id,
    fields: calendarReminderFields(settings),
    assertCurrent: assertCurrent,
    offlineProfile: offlineProfile,
  );

  Future<void> _updateCalendarFields({
    required String owner,
    required String id,
    required Map<String, Object?> fields,
    required void Function() assertCurrent,
    OfflineProfile? offlineProfile,
  }) async {
    const resource = TableNames.calendarEvents;
    final database = await _db;
    await database.transaction((transaction) async {
      assertCurrent();
      if (offlineProfile == null) _assertDeleteAllowed(owner);
      final previous = await _records
          .record(_recordKey(owner, resource, id))
          .get(transaction);
      final data = previous?['data'];
      if (data is! Map) throw StateError('Calendar event unavailable');
      await _putInTransaction(
        transaction,
        owner: owner,
        resource: resource,
        id: id,
        data: {...Map<String, Object?>.from(data), ...fields},
        syncState: LocalSyncState.modifiedLocally,
        originalCloudId: previous?['original_cloud_id'] as String?,
        assertActive: assertCurrent,
        offlineProfile: offlineProfile,
        expectedExisting: true,
      );
    });
    _invalidateResource(owner, resource);
  }

  Future<void> updateLedgerAccountIdentity({
    required String owner,
    required String resource,
    required String id,
    required String name,
    required AccountCategory category,
    required void Function() assertCurrent,
    OfflineProfile? offlineProfile,
  }) async {
    if (!_isLedgerAccountResource(resource) ||
        !ModelLedgerAccountCategory.visible.contains(category) ||
        name.trim().isEmpty) {
      throw ArgumentError('Invalid ledger account');
    }
    final database = await _db;
    await database.transaction((transaction) async {
      assertCurrent();
      if (offlineProfile == null) _assertDeleteAllowed(owner);
      if (offlineProfile != null && offlineProfile.account != owner) {
        throw StateError('Offline account changed');
      }
      final previous = await _records
          .record(_recordKey(owner, resource, id))
          .get(transaction);
      final row = previous?['data'] as Map?;
      if (!ModelLedgerAccountCategory.isActive(row)) {
        throw StateError('Ledger account unavailable');
      }
      await _putInTransaction(
        transaction,
        owner: owner,
        resource: resource,
        id: id,
        data: {
          ...Map<String, Object?>.from(row!),
          'account': name.trim(),
          'category': category.name,
        },
        syncState: LocalSyncState.modifiedLocally,
        assertActive: assertCurrent,
        offlineProfile: offlineProfile,
        expectedExisting: true,
        validateNewLedger: true,
      );
    });
    _invalidateResource(owner, resource);
  }

  Future<bool> switchAccountingCurrency({
    required String owner,
    required String id,
    required String currency,
    required void Function() assertCurrent,
    OfflineProfile? offlineProfile,
  }) async {
    const resource = TableNames.accountingAccount;
    const details = TableNames.accountingDetail;
    if (!currencyList.contains(currency)) throw ArgumentError.value(currency);
    final database = await _db;
    final ownerKey = owner.trim().toLowerCase();
    final changed = await database.transaction((txn) async {
      assertCurrent();
      final key = _recordKey(ownerKey, resource, id);
      final previous = await _records.record(key).get(txn);
      final row = previous?['data'] as Map?;
      if (!ModelLedgerAccountCategory.isActive(row)) {
        throw StateError('Ledger account unavailable');
      }
      if (row!['main_currency'] == currency) return false;
      final totalKey = _ledgerTotalKey(ownerKey, details, {
        'account_id': id,
        'currency': currency,
      })!;
      var total = tryParseNumValue(
        (await _settings.record(totalKey).get(txn))?['value'],
      );
      if (total == null) {
        final matches = await _records.find(
          txn,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', ownerKey),
              Filter.equals('resource', details),
              Filter.equals('data.account_id', id),
              Filter.equals('data.currency', currency),
            ]),
          ),
        );
        total = matches.fold<num>(
          0,
          (sum, snapshot) =>
              sum +
              _ledgerValue(details, (snapshot.value['data'] as Map)['value']),
        );
      }
      await _putInTransaction(
        txn,
        owner: ownerKey,
        resource: resource,
        id: id,
        data: {
          ...Map<String, Object?>.from(row),
          'main_currency': currency,
          'balance': total,
          'exchange_rate': null,
        },
        syncState: LocalSyncState.modifiedLocally,
        originalCloudId: previous?['original_cloud_id'] as String?,
        assertActive: assertCurrent,
        expectedExisting: true,
        offlineProfile: offlineProfile,
      );
      return true;
    });
    if (changed) _invalidateResource(ownerKey, resource);
    return changed;
  }

  static const _gameCatalogResource = 'local_game_catalog_snapshot';
  static const _gameCatalogId = 'catalog';

  Future<Map<String, dynamic>?> readGameCatalogSnapshot(String owner) =>
      readOnlyRow(
        owner: owner,
        resource: _gameCatalogResource,
        id: _gameCatalogId,
      );

  Future<void> writeGameCatalogSnapshot(
    String owner, {
    required String version,
    required List<Map<String, dynamic>> rows,
    void Function()? assertActive,
  }) => _put(
    owner: owner,
    resource: _gameCatalogResource,
    id: _gameCatalogId,
    data: {'version': version, 'rows': rows},
    syncState: LocalSyncState.localOnly,
    assertActive: assertActive,
  );

  Future<void> putOffline({
    required OfflineProfile profile,
    required void Function() assertActive,
    required String resource,
    required String id,
    required Map<String, Object?> data,
    required LocalSyncState syncState,
    bool? expectedExisting,
  }) => _put(
    owner: profile.account,
    resource: resource,
    id: id,
    data: data,
    syncState: syncState,
    offlineProfile: profile,
    assertActive: assertActive,
    expectedExisting: expectedExisting,
    validateNewLedger: true,
  );

  Future<void> _put({
    required String owner,
    required String resource,
    required String id,
    required Map<String, Object?> data,
    required LocalSyncState syncState,
    String? originalCloudId,
    OfflineProfile? offlineProfile,
    void Function()? assertActive,
    bool? expectedExisting,
    bool validateNewLedger = false,
  }) async {
    if (offlineProfile == null) _assertDeleteAllowed(owner);
    final database = await _db;
    await database.transaction(
      (transaction) => _putInTransaction(
        transaction,
        owner: owner,
        resource: resource,
        id: id,
        data: data,
        syncState: syncState,
        originalCloudId: originalCloudId,
        offlineProfile: offlineProfile,
        assertActive: assertActive,
        expectedExisting: expectedExisting,
        validateNewLedger: validateNewLedger,
      ),
    );
    _invalidateResource(owner, resource);
  }

  /// Reads and writes using one account-bound transaction. Returning or throwing
  /// before commit cannot leave partially applied calendar or ledger records.
  Future<void> writeOfflineAtomically({
    required OfflineProfile profile,
    required void Function() assertActive,
    required Future<void> Function(
      Future<Map<String, dynamic>?> Function(String resource, String id) read,
      Future<void> Function(
        String resource,
        String id,
        Map<String, Object?> data, {
        required bool exists,
      })
      write,
    )
    operation,
  }) async {
    final owner = profile.account;
    final touched = <String>{};
    final database = await _db;
    await database.transaction((transaction) async {
      await _assertOfflineWrite(transaction, owner, profile, assertActive);
      await operation(
        (resource, id) async {
          assertActive();
          profile.requireResource(resource);
          final row = await _records
              .record(_recordKey(owner, resource, id))
              .get(transaction);
          final data = row?['data'];
          return data is Map ? Map<String, dynamic>.from(data) : null;
        },
        (resource, id, data, {required exists}) async {
          await _putInTransaction(
            transaction,
            owner: owner,
            resource: resource,
            id: id,
            data: data,
            syncState: exists
                ? LocalSyncState.modifiedLocally
                : LocalSyncState.localOnly,
            offlineProfile: profile,
            assertActive: assertActive,
            expectedExisting: exists,
          );
          touched.add(resource);
        },
      );
      assertActive();
    });
    for (final resource in touched) {
      _invalidateResource(owner, resource);
    }
  }

  Future<void> _putInTransaction(
    Transaction transaction, {
    required String owner,
    required String resource,
    required String id,
    required Map<String, Object?> data,
    required LocalSyncState syncState,
    String? originalCloudId,
    OfflineProfile? offlineProfile,
    void Function()? assertActive,
    bool? expectedExisting,
    bool validateNewLedger = false,
    bool archiveReplacement = false,
  }) async {
    offlineProfile?.requireResource(resource);
    final record = _records.record(_recordKey(owner, resource, id));
    final previous = await record.get(transaction);
    if (offlineProfile != null) {
      await _assertOfflineWrite(
        transaction,
        owner,
        offlineProfile,
        assertActive,
      );
    }
    assertActive?.call();
    final existed = previous != null;
    if (archiveReplacement &&
        (!existed ||
            (resource != TableNames.accountingDetail &&
                resource != TableNames.pointRecordDetail) ||
            data['group'] != PersonalDateCleanupPlan.archiveGroup)) {
      throw StateError('Invalid archive replacement');
    }
    if (expectedExisting != null && expectedExisting != existed) {
      throw StateError('offline_record_changed');
    }
    final ownerKey = owner.toLowerCase();
    if (!archiveReplacement &&
        offlineProfile == null &&
        (_createAllowed[ownerKey] == false ||
            _writeChecks[ownerKey]?.call() == false)) {
      throw StateError('local_subscription_expired_read_only');
    }
    final oldData = previous?['data'] as Map?;
    if (validateNewLedger &&
        _isLedgerAccountResource(resource) &&
        (!existed ||
            data['account'] != oldData?['account'] ||
            data['category'] != oldData?['category'])) {
      final name = parseStringValue(data['account']).trim().toLowerCase();
      final category = ModelLedgerAccountCategory.normalize(data['category']);
      final duplicate = await _records.findFirst(
        transaction,
        finder: Finder(
          filter: Filter.and([
            Filter.equals('owner', ownerKey),
            Filter.equals('resource', resource),
            Filter.custom((snapshot) {
              final record = snapshot.value as Map;
              if (record['id'] == id) return false;
              final row = record['data'] as Map?;
              return ModelLedgerAccountCategory.isActive(row) &&
                  parseStringValue(row?['account']).trim().toLowerCase() ==
                      name &&
                  ModelLedgerAccountCategory.normalize(row?['category']) ==
                      category;
            }),
          ]),
        ),
      );
      if (duplicate != null) throw const DuplicateLedgerAccountName();
      assertActive?.call();
    }
    final updatedAt = DateTime.now().toUtc().toIso8601String();
    await record.put(transaction, {
      'owner': owner.toLowerCase(),
      'resource': resource,
      'id': id,
      'data': data,
      'sync_state': syncState.name,
      'original_cloud_id':
          originalCloudId ??
          (offlineProfile != null ||
                  (resource == TableNames.memoryTrace &&
                      expectedExisting == true)
              ? (previous?['original_cloud_id'])
              : null),
      'updated_at': updatedAt,
    });
    await RepositoryLocalOfflineRecordIndex.put(
      transaction,
      key: _recordKey(owner, resource, id),
      owner: ownerKey,
      resource: resource,
      id: id,
      data: data,
      updatedAt: updatedAt,
    );
    await _adjustLedgerTotal(
      transaction,
      owner,
      resource,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustLedgerStatistics(
      transaction,
      owner,
      resource,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustLedgerDay(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustDetailScope(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    await _adjustCalendarWindow(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    await _adjustEventDateIndex(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    await _adjustLedgerTotal(transaction, owner, resource, data, 1);
    await _adjustLedgerStatistics(transaction, owner, resource, data, 1);
    await _adjustLedgerDay(transaction, owner, resource, id, data, 1);
    await _adjustDetailScope(transaction, owner, resource, id, data, true);
    await _adjustCalendarWindow(transaction, owner, resource, id, data, true);
    await _adjustEventDateIndex(transaction, owner, resource, id, data, true);
    await _seedDefaultAccount(transaction, owner, resource, id, data);
    if (!existed) await _adjustCount(transaction, owner, resource, 1);
    assertActive?.call();
  }

  /// Reads one owner/resource-scoped key without loading the resource list.
  /// As with [readOnlyRows], nested values must be treated as read-only.
  Future<Map<String, dynamic>?> readOnlyRow({
    required String owner,
    required String resource,
    required String id,
  }) async {
    final snapshot = await _records
        .record(_recordKey(owner, resource, id))
        .get(await _db)
        .timeout(const Duration(seconds: 10));
    if (snapshot == null) return null;
    return Map<String, dynamic>.unmodifiable(snapshot['data']! as Map);
  }

  Future<Set<String>> existingRecordIds({
    required String owner,
    required String resource,
    required Set<String> ids,
    bool Function(Map)? matches,
  }) async {
    if (ids.isEmpty) return {};
    final keys = [for (final id in ids) _recordKey(owner, resource, id)];
    final snapshots = await _records.records(keys).get(await _db);
    return {
      for (final row in snapshots)
        if (row?['id'] case final String id)
          if (matches == null || matches(row!['data'] as Map)) id,
    };
  }

  /// Bounded export read; only the projection leaves the local data layer.
  Future<({List<Map<String, dynamic>> rows, String? nextId})>
  readLocalExportPage({
    required String owner,
    required String resource,
    required Iterable<String> fields,
    String? afterId,
  }) async {
    const batch = 128;
    final snapshots = await _records.find(
      await _db,
      finder: Finder(
        filter: Filter.and([
          Filter.equals('owner', owner),
          Filter.equals('resource', resource),
          if (afterId != null) Filter.greaterThan('id', afterId),
        ]),
        sortOrders: [SortOrder('id')],
        limit: batch + 1,
      ),
    );
    Map<String, dynamic> project(Map row) => {
      for (final field in fields)
        if (row.containsKey(field)) field: row[field],
    };
    final page = snapshots.take(batch);
    final rows = <Map<String, dynamic>>[];
    for (final snapshot in page) {
      final row = snapshot.value['data'];
      if (row is! Map) continue;
      rows.add({
        'table_name': resource,
        'record': {
          ...project(row),
          if (row['sub_events'] case final List subEvents)
            'sub_events': [
              for (final event in subEvents.whereType<Map>()) project(event),
            ],
        },
      });
    }
    return (
      rows: rows,
      nextId: snapshots.length > batch ? page.last.value['id'] as String : null,
    );
  }

  Future<List<Map<String, dynamic>>> list({
    required String owner,
    required String resource,
  }) async {
    final rows = await readOnlyRows(owner: owner, resource: resource);
    return rows.map(Map<String, dynamic>.from).toList();
  }

  /// Shares cached rows for query-only consumers. The list and row maps cannot
  /// be modified; nested field values must also be treated as read-only.
  Future<List<Map<String, dynamic>>> readOnlyRows({
    required String owner,
    required String resource,
  }) async {
    final cacheKey = _resourceCacheKey(owner, resource);
    final request = _listCache[cacheKey] ??= _loadList(owner, resource);
    try {
      return await request;
    } catch (_) {
      if (identical(_listCache[cacheKey], request)) {
        _listCache.remove(cacheKey);
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> _loadList(
    String owner,
    String resource, {
    bool Function(Map data)? matches,
    Set<String>? fields,
  }) async {
    final snapshots = await _records
        .find(
          await _db,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
              if (matches != null)
                Filter.custom((snapshot) {
                  final value = snapshot.value;
                  final data = value is Map ? value['data'] : null;
                  return data is Map && matches(data);
                }),
            ]),
          ),
        )
        .timeout(const Duration(seconds: 10));
    return List<Map<String, dynamic>>.unmodifiable(
      snapshots.map((snapshot) {
        final data = snapshot.value['data']! as Map;
        return Map<String, dynamic>.unmodifiable(
          fields == null
              ? data
              : {for (final field in fields) field: data[field]},
        );
      }),
    );
  }

  /// Filter before projecting rows, without populating the whole-resource cache.
  Future<List<Map<String, dynamic>>> readOnlyMatchingRows({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    Object? cacheScope,
  }) => _readMatchingRows(
    owner: owner,
    resource: resource,
    matches: matches,
    cacheScope: cacheScope,
  );

  Future<List<Map<String, dynamic>>> readLedgerAccountOptionRows({
    required String owner,
    required String resource,
    required String keyword,
    required bool Function(Map data) matches,
  }) => _readMatchingRows(
    owner: owner,
    resource: resource,
    matches: matches,
    cacheScope: (#ledgerAccountOptions, keyword),
    fields: const {'id', 'account', 'created_at', 'category'},
  );

  Future<List<Map<String, dynamic>>> _readMatchingRows({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    Object? cacheScope,
    Set<String>? fields,
  }) async {
    if (cacheScope == null) {
      return _loadList(owner, resource, matches: matches, fields: fields);
    }
    final key = _resourceCacheKey(owner, resource);
    final previous = _scopedLists[key];
    final request = previous != null && previous.$1 == cacheScope
        ? previous.$2
        : _loadList(owner, resource, matches: matches, fields: fields);
    _scopedLists[key] = (cacheScope, request);
    try {
      return await request;
    } catch (_) {
      if (identical(_scopedLists[key]?.$2, request)) _scopedLists.remove(key);
      rethrow;
    }
  }

  void clearLedgerAccountOptionReads(String owner) {
    for (final resource in ['accounting_account', 'point_record_account']) {
      _scopedLists.remove(_resourceCacheKey(owner, resource));
    }
  }

  /// Returns only the first matching row and never fills the whole-resource
  /// cache. Use this for existence checks and targeted recovery paths.
  Future<Map<String, dynamic>?> readOnlyFirstMatchingRow({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
  }) async {
    final snapshots = await _records
        .find(
          await _db,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
              Filter.custom((snapshot) {
                final value = snapshot.value;
                final data = value is Map ? value['data'] : null;
                return data is Map && matches(data);
              }),
            ]),
            limit: 1,
          ),
        )
        .timeout(const Duration(seconds: 10));
    if (snapshots.isEmpty) return null;
    return Map<String, dynamic>.unmodifiable(
      snapshots.single.value['data']! as Map,
    );
  }

  /// Returns a bounded owner/resource page after filtering in the database.
  Future<List<Map<String, dynamic>>> readOnlyMatchingPage({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    required int offset,
    required int limit,
  }) => _readMatchingPage(
    owner: owner,
    resource: resource,
    matches: matches,
    offset: offset,
    limit: limit,
  );

  Future<List<Map<String, dynamic>>> readOfflineMatchingPage({
    required OfflineProfile profile,
    required String resource,
    required bool Function(Map data) matches,
    required int offset,
    required int? limit,
    void Function(Map data)? onMatch,
  }) async {
    profile.requireResource(resource);
    return RepositoryLocalOfflineRecordIndex.read(
      await _db,
      records: _records,
      owner: profile.account,
      resource: resource,
      matches: matches,
      offset: offset,
      limit: limit,
      onMatch: onMatch,
    );
  }

  Future<OfflineMemoryPage> readOfflineMemoryPage({
    required OfflineProfile profile,
    required ModelOfflineMemorySearch search,
    required int offset,
    required int limit,
    String? city,
    Set<String>? cities,
    required bool includeCounts,
  }) async {
    profile.requireResource(TableNames.memoryTrace);
    return readMemoryBrowserPage(
      owner: profile.account,
      search: search,
      offset: offset,
      limit: limit,
      city: city,
      cities: cities,
      includeCounts: includeCounts,
    );
  }

  /// Write a derived thumbnail without altering the original, ordering or sync status.
  Future<void> backfillMemoryThumbnail({
    required String owner,
    required String id,
    required String expectedImage,
    required String thumbnail,
    OfflineProfile? profile,
    void Function()? assertCurrent,
  }) async {
    const resource = TableNames.memoryTrace;
    final database = await _db;
    var changed = false;
    await database.transaction((txn) async {
      assertCurrent?.call();
      if (profile != null) {
        profile.requireResource(resource);
        await _assertOfflineWrite(txn, owner, profile, assertCurrent);
      }
      final key = _recordKey(owner, resource, id);
      final record = _records.record(key);
      final snapshot = await record.get(txn);
      final row = snapshot?['data'];
      if (row is! Map ||
          row['master_graph_url'] != expectedImage ||
          parseStringValue(row['thumbnail_base64']).isNotEmpty) {
        return;
      }
      assertCurrent?.call();
      final data = {
        ...Map<String, Object?>.from(row),
        'thumbnail_base64': thumbnail,
      };
      await record.put(txn, {...snapshot!, 'data': data});
      await RepositoryLocalOfflineRecordIndex.put(
        txn,
        key: key,
        owner: owner.toLowerCase(),
        resource: resource,
        id: id,
        data: data,
        updatedAt: parseStringValue(snapshot['updated_at']),
      );
      changed = true;
    });
    if (changed) _invalidateResource(owner, resource);
  }

  /// Save a device-only derivative if neither the original nor the cover changed.
  Future<void> backfillLocalLedgerThumbnail({
    required String owner,
    OfflineProfile? profile,
    required String resource,
    required String id,
    required String expectedImage,
    required Object? expectedThumbnail,
    required String thumbnail,
    required void Function() assertCurrent,
  }) async {
    if (!_isLedgerAccountResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    profile?.requireResource(resource);
    final database = await _db;
    await database.transaction((txn) async {
      assertCurrent();
      if (profile != null) {
        await _assertOfflineWrite(txn, owner, profile, assertCurrent);
      } else {
        final location = await _settings
            .record('${owner.toLowerCase()}::preferred_location')
            .get(txn);
        if (_storedLocation(location) != DataStorageLocation.local) return;
      }
      final record = _records.record(_recordKey(owner, resource, id));
      final snapshot = await record.get(txn);
      final row = snapshot?['data'];
      if (row is! Map ||
          !ModelLedgerAccountCategory.isActive(row) ||
          row['master_graph_url'] != expectedImage ||
          row['thumbnail_base64'] != expectedThumbnail) {
        return;
      }
      assertCurrent();
      // The account-list index doesn't contain images. Keep its revision,
      // record timestamp and transfer metadata unchanged.
      await record.put(txn, {
        ...snapshot!,
        'data': {
          ...Map<String, Object?>.from(row),
          'thumbnail_base64': thumbnail,
        },
      });
      assertCurrent();
    });
  }

  Future<OfflineMemoryPage> readMemoryBrowserPage({
    required String owner,
    required ModelOfflineMemorySearch search,
    required int offset,
    required int limit,
    required String? city,
    Set<String>? cities,
    required bool includeCounts,
  }) async => RepositoryLocalOfflineRecordIndex.readMemoryPage(
    await _db,
    records: _records,
    owner: owner,
    search: search,
    offset: offset,
    limit: limit,
    city: city,
    cities: cities,
    includeCounts: includeCounts,
  );

  Future<List<String>> readOfflineEventLedgerIds({
    required OfflineProfile profile,
    required String resource,
    required String eventId,
  }) async {
    profile.requireResource(resource);
    return RepositoryLocalOfflineRecordIndex.linkedAccounts(
      await _db,
      records: _records,
      owner: profile.account,
      resource: resource,
      eventId: eventId,
    );
  }

  Future<List<Map<String, dynamic>>> _readMatchingPage({
    required String owner,
    required String resource,
    required bool Function(Map data) matches,
    required int offset,
    required int limit,
  }) async {
    if (offset < 0 || limit < 1) throw ArgumentError('Invalid local page');
    final snapshots = await _records
        .find(
          await _db,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
              Filter.custom((snapshot) {
                final value = snapshot.value;
                final data = value is Map ? value['data'] : null;
                return data is Map && matches(data);
              }),
            ]),
            offset: offset,
            limit: limit,
          ),
        )
        .timeout(const Duration(seconds: 10));
    return List.unmodifiable([
      for (final snapshot in snapshots)
        Map<String, dynamic>.unmodifiable(snapshot.value['data']! as Map),
    ]);
  }

  Future<void> delete({
    required String owner,
    required String resource,
    required String id,
  }) => _delete(owner: owner, resource: resource, id: id);

  Future<void> deleteOffline({
    required OfflineProfile profile,
    required void Function() assertActive,
    required String resource,
    required String id,
  }) => _delete(
    owner: profile.account,
    resource: resource,
    id: id,
    offlineProfile: profile,
    assertActive: assertActive,
  );

  Future<void> _delete({
    required String owner,
    required String resource,
    required String id,
    OfflineProfile? offlineProfile,
    void Function()? assertActive,
  }) async {
    offlineProfile?.requireResource(resource);
    if (offlineProfile == null) _assertDeleteAllowed(owner);
    final database = await _db;
    await database.transaction((transaction) async {
      final record = _records.record(_recordKey(owner, resource, id));
      final previous = await record.get(transaction);
      if (offlineProfile != null) {
        await _assertOfflineWrite(
          transaction,
          owner,
          offlineProfile,
          assertActive,
        );
      }
      assertActive?.call();
      final existed = previous != null;
      if (offlineProfile != null &&
          resource == TableNames.memoryTrace &&
          !existed) {
        throw StateError('Memory unavailable');
      }
      await _deleteInTransaction(transaction, owner, resource, id, previous);
      assertActive?.call();
    });
    _invalidateResource(owner, resource);
  }

  Future<void> _deleteInTransaction(
    Transaction transaction,
    String owner,
    String resource,
    String id,
    Map? previous,
  ) async {
    await _records.record(_recordKey(owner, resource, id)).delete(transaction);
    await RepositoryLocalOfflineRecordIndex.delete(
      transaction,
      _recordKey(owner, resource, id),
      resource,
    );
    await _adjustLedgerTotal(
      transaction,
      owner,
      resource,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustLedgerStatistics(
      transaction,
      owner,
      resource,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustLedgerDay(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      -1,
    );
    await _adjustDetailScope(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    await _adjustCalendarWindow(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    await _adjustEventDateIndex(
      transaction,
      owner,
      resource,
      id,
      previous?['data'] as Map?,
      false,
    );
    if (previous != null) await _adjustCount(transaction, owner, resource, -1);
  }

  Future<PersonalDateCleanupPreview> cleanupPersonalBefore({
    required String owner,
    required DateTime cutoff,
    required Set<PersonalCleanupModule> modules,
    required void Function() ensureCurrent,
    OfflineProfile? offlineProfile,
    String? confirmedToken,
  }) async {
    final selected = Set<PersonalCleanupModule>.unmodifiable(modules);
    final resources = selected.expand((module) => module.resources).toList();
    if (resources.isEmpty) throw ArgumentError('Select cleanup modules');
    if (DateTime(
      cutoff.year,
      cutoff.month,
      cutoff.day,
    ).isAfter(DateTime.now())) {
      throw ArgumentError('Invalid cutoff');
    }
    _assertDeleteAllowed(owner);
    ensureCurrent();
    final database = await _db;
    final touched = <String>{};
    final preview = await database.transaction((txn) async {
      ensureCurrent();
      if (offlineProfile != null) {
        for (final resource in resources) {
          offlineProfile.requireResource(resource);
        }
        await _assertOfflineWrite(txn, owner, offlineProfile, ensureCurrent);
      }
      final snapshots = await _records.find(
        txn,
        finder: Finder(
          filter: Filter.and([
            Filter.equals('owner', owner.toLowerCase()),
            Filter.inList('resource', resources),
          ]),
        ),
      );
      final plan = PersonalDateCleanupPlan.build(cutoff, [
        for (final snapshot in snapshots)
          (
            resource: snapshot.value['resource'] as String,
            id: snapshot.value['id'] as String,
            data: Map<String, Object?>.from(snapshot.value['data'] as Map),
            version: parseStringValue(snapshot.value['updated_at']),
          ),
      ], selected);
      ensureCurrent();
      if (confirmedToken == null) return plan.preview;
      if (confirmedToken != plan.preview.token) {
        throw StateError('personal_date_cleanup_preview_changed');
      }
      final byKey = {
        for (final snapshot in snapshots) snapshot.key: snapshot.value,
      };
      for (final replacement in plan.replace) {
        final row = replacement.row;
        final previous = byKey[_recordKey(owner, row.resource, row.id)]!;
        await _putInTransaction(
          txn,
          owner: owner,
          resource: row.resource,
          id: row.id,
          data: replacement.data,
          syncState: LocalSyncState.modifiedLocally,
          originalCloudId: previous['original_cloud_id'] as String?,
          assertActive: ensureCurrent,
          offlineProfile: offlineProfile,
          expectedExisting: true,
          archiveReplacement: true,
        );
        touched.add(row.resource);
      }
      for (final row in plan.remove) {
        ensureCurrent();
        await _deleteInTransaction(
          txn,
          owner,
          row.resource,
          row.id,
          byKey[_recordKey(owner, row.resource, row.id)]!,
        );
        touched.add(row.resource);
      }
      _assertDeleteAllowed(owner);
      if (offlineProfile != null) {
        await _assertOfflineWrite(txn, owner, offlineProfile, ensureCurrent);
      }
      ensureCurrent();
      return PersonalDateCleanupPreview(
        plan.preview.token,
        plan.preview.reclaimed,
        plan.preview.monthly,
        changedModules: Set.unmodifiable(
          selected.where((module) => module.resources.any(touched.contains)),
        ),
        calendarIds: [
          for (final row in plan.remove)
            if (row.resource == TableNames.calendarEvents) row.id,
        ],
      );
    });
    for (final resource in touched) {
      _invalidateResource(owner, resource);
    }
    return preview;
  }

  Future<void> _assertOfflineWrite(
    DatabaseClient txn,
    String owner,
    OfflineProfile profile,
    void Function()? assertActive,
  ) async {
    if (assertActive == null || owner != profile.account) {
      throw StateError('offline_session_locked');
    }
    final current = await _offlineProfiles.record(owner).get(txn);
    final location = await _settings
        .record('$owner::preferred_location')
        .get(txn);
    final end = DateTime.tryParse('${current?['expires_at'] ?? ''}');
    if (current?['version'] != 1 ||
        current?['user_id'] != profile.userId ||
        current?['salt'] != profile.credentialId ||
        !mapEquals(
          OfflineProfile.decodeModules(current?['offline_modules']),
          profile.modules,
        ) ||
        end == null ||
        !DateTime.now().isBefore(end) ||
        _storedLocation(location) != DataStorageLocation.local) {
      throw StateError('offline_session_locked');
    }
    assertActive();
  }

  Future<void> deleteAllRecords({required String owner}) async {
    _assertDeleteAllowed(owner);
    final database = await _db;
    await database.transaction((transaction) async {
      await _records.delete(
        transaction,
        finder: Finder(filter: Filter.equals('owner', owner.toLowerCase())),
      );
      await RepositoryLocalOfflineRecordIndex.deleteOwner(
        transaction,
        owner.toLowerCase(),
      );
      await _settings.delete(
        transaction,
        finder: Finder(
          filter: Filter.custom((record) {
            final key = record.key.toString();
            final prefix = '${owner.toLowerCase()}::';
            return key.startsWith('${prefix}record_count::') ||
                key.startsWith('${prefix}ledger_total::') ||
                key.startsWith('${prefix}ledger_statistics::') ||
                key.startsWith('${prefix}ledger_day::') ||
                key.startsWith('${prefix}ledger_scope::') ||
                key.startsWith('${prefix}default_account::') ||
                key.startsWith('${prefix}calendar_window::') ||
                key.startsWith('${prefix}event_date_index::');
          }),
        ),
      );
    });
    _invalidateOwner(owner);
  }

  Future<bool> contains({
    required String owner,
    required String resource,
    required String id,
  }) async {
    return await _records
            .record(_recordKey(owner, resource, id))
            .get(await _db) !=
        null;
  }

  Future<int> count({required String owner, required String resource}) async {
    final database = await _db;
    final cached = await _cachedCount(database, owner, resource);
    if (cached != null) return cached;

    return database.transaction((transaction) async {
      final existing = await _cachedCount(transaction, owner, resource);
      if (existing != null) return existing;
      final value = await _records.count(
        transaction,
        filter: Filter.and([
          Filter.equals('owner', owner.toLowerCase()),
          Filter.equals('resource', resource),
        ]),
      );
      await _setCount(transaction, owner, resource, value);
      return value;
    });
  }

  Future<Map<String, int>> countByResources({
    required String owner,
    required Iterable<String> resources,
  }) async {
    final requested = resources.toSet().toList(growable: false);
    if (requested.isEmpty) return const {};
    final database = await _db;
    return database.transaction((tx) async {
      final cached = await _settings
          .records([
            for (final resource in requested) _countKey(owner, resource),
          ])
          .get(tx);
      final counts = <String, int>{};
      for (var i = 0; i < requested.length; i++) {
        final resource = requested[i];
        final known = tryParseIntValue(cached[i]?['value']);
        if (known != null) {
          counts[resource] = known;
          continue;
        }
        final value = await _records.count(
          tx,
          filter: Filter.and([
            Filter.equals('owner', owner.toLowerCase()),
            Filter.equals('resource', resource),
          ]),
        );
        await _setCount(tx, owner, resource, value);
        counts[resource] = value;
      }
      return counts;
    });
  }

  /// Reads only one account/type detail scope. Existing installs build the
  /// persistent ID index once; later writes maintain it transactionally.
  Future<List<Map<String, dynamic>>> ledgerScopeRows({
    required String owner,
    required String resource,
    required String accountId,
    required String type,
  }) async {
    if (!_isLedgerDetailResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    final probe = {'account_id': accountId, 'type': type};
    final key = _detailScopeKey(owner, resource, probe);
    final database = await _db;
    var cached = await _settings.record(key).get(database);
    if (cached?['ids'] is! List) {
      cached = await database.transaction((transaction) async {
        final existing = await _settings.record(key).get(transaction);
        if (existing?['ids'] is List) return existing;
        final snapshots = await _records.find(
          transaction,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
              Filter.custom((snapshot) {
                final value = snapshot.value;
                if (value is! Map) return false;
                final data = value['data'];
                return data is Map &&
                    parseStringValue(data['account_id']) == accountId &&
                    parseStringValue(data['type']).toLowerCase() ==
                        type.toLowerCase();
              }),
            ]),
          ),
        );
        final built = <String, Object?>{
          'ids': [
            for (final snapshot in snapshots)
              parseStringValue(snapshot.value['id']),
          ],
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        await _settings.record(key).put(transaction, built);
        return built;
      });
    }
    final index = cached;
    if (index == null || index['ids'] is! List) {
      throw StateError('Local ledger scope index was not created');
    }
    final snapshots = await _records
        .records([
          for (final id in index['ids'] as List)
            _recordKey(owner, resource, parseStringValue(id)),
        ])
        .get(database);
    return List.unmodifiable([
      for (final snapshot in snapshots)
        if (snapshot?['data'] case final Map data)
          Map<String, dynamic>.unmodifiable(data),
    ]);
  }

  /// Returns the current local calendar window without loading all events.
  Future<List<Map<String, dynamic>>> calendarRowsInRange({
    required String owner,
    required String resource,
    required DateTime start,
    required DateTime end,
    bool includeCompleted = false,
  }) async {
    if (resource != 'calendar_events' || !end.isAfter(start)) {
      throw ArgumentError('Invalid calendar range');
    }
    final key = _calendarWindowKey(owner, resource);
    final database = await _db;
    Future<List<RecordSnapshot<String, Map<String, Object?>>>> findWindow() =>
        _records.find(
          database,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
              Filter.custom((snapshot) {
                final value = snapshot.value;
                if (value is! Map) return false;
                final data = value['data'];
                return data is Map &&
                    _calendarMatches(
                      data,
                      start,
                      end,
                      includeCompleted: includeCompleted,
                    );
              }),
            ]),
          ),
        );
    // The dashboard index excludes completed events. A full calendar month
    // must keep them visible and must not overwrite that index.
    if (includeCompleted) {
      return List.unmodifiable([
        for (final snapshot in await findWindow())
          Map<String, dynamic>.unmodifiable(snapshot.value['data'] as Map),
      ]);
    }
    var cached = await _settings.record(key).get(database);
    final cachedStart = tryParseDateTimeValue(cached?['start'], toLocal: true);
    final cachedEnd = tryParseDateTimeValue(cached?['end'], toLocal: true);
    if (cached?['ids'] is! List || cachedStart != start || cachedEnd != end) {
      final snapshots = await findWindow();
      cached = <String, Object?>{
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'ids': [
          for (final snapshot in snapshots)
            parseStringValue(snapshot.value['id']),
        ],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await _settings.record(key).put(database, cached);
    }
    final index = cached;
    if (index == null || index['ids'] is! List) {
      throw StateError('Local calendar window index was not created');
    }
    final rows = <Map<String, dynamic>>[];
    for (final id in index['ids'] as List) {
      final snapshot = await _records
          .record(_recordKey(owner, resource, parseStringValue(id)))
          .get(database);
      final data = snapshot?['data'];
      if (data is Map) rows.add(Map<String, dynamic>.unmodifiable(data));
    }
    return List.unmodifiable(rows);
  }

  /// Returns the first valid local account using a persistent pointer.
  Future<Map<String, dynamic>?> defaultAccount({
    required String owner,
    required String resource,
  }) async {
    if (!_isLedgerAccountResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    final database = await _db;
    final setting = _settings.record(_defaultAccountKey(owner, resource));
    final cached = await setting.get(database);
    final id = parseStringValue(cached?['id']);
    if (id.isNotEmpty) {
      final row = await readOnlyRow(owner: owner, resource: resource, id: id);
      if (row?['is_valid'] == true) return row;
    }
    final snapshots = await _records.find(
      database,
      finder: Finder(
        filter: Filter.and([
          Filter.equals('owner', owner.toLowerCase()),
          Filter.equals('resource', resource),
          Filter.custom((snapshot) {
            final value = snapshot.value;
            if (value is! Map) return false;
            final data = value['data'];
            return data is Map && data['is_valid'] == true;
          }),
        ]),
        limit: 1,
      ),
    );
    if (snapshots.isEmpty) {
      await setting.delete(database);
      return null;
    }
    final snapshot = snapshots.first;
    await setting.put(database, {
      'id': parseStringValue(snapshot.value['id']),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
    final data = snapshot.value['data'];
    if (data is! Map) return null;
    return Map<String, dynamic>.unmodifiable(data);
  }

  /// Reads only events whose local calendar date is inside the inclusive
  /// window. Missing and malformed dates remain visible as in the legacy
  /// local query, without forcing every dated row to be loaded.
  Future<List<Map<String, dynamic>>> eventRowsInRange({
    required String owner,
    required String resource,
    required DateTime start,
    required DateTime end,
  }) async {
    if (!_isIndexedEventResource(resource) || end.isBefore(start)) {
      throw ArgumentError('Invalid event range');
    }
    final database = await _db;
    final index = await _eventDateIndex(database, owner, resource);
    final from = DateTime(start.year, start.month, start.day);
    final through = DateTime(end.year, end.month, end.day);
    final entries = index['entries']! as List;
    return _readEventIndexRows(
      database,
      owner,
      resource,
      entries,
      fromIndex: _firstEventOnOrAfter(entries, from),
      endIndex: _firstEventOnOrAfter(
        entries,
        DateTime(through.year, through.month, through.day + 1),
      ),
      undated: (index['undated_ids']! as List).map(parseStringValue),
    );
  }

  int _firstEventOnOrAfter(List entries, DateTime boundary) {
    // Whole-second midnight boundaries include every fractional form at or after the boundary.
    final encoded = boundary.toUtc().toIso8601String();
    final prefix = encoded.substring(0, encoded.length - 1);
    var low = 0;
    var high = entries.length;
    while (low < high) {
      final mid = low + ((high - low) >> 1);
      final value = (entries[mid] as Map)['date'] as String;
      if (value.compareTo(prefix) < 0) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  Future<List<Map<String, dynamic>>> _readEventIndexRows(
    Database database,
    String owner,
    String resource,
    List entries, {
    required int fromIndex,
    required int endIndex,
    required Iterable<String> undated,
  }) async {
    final keys = [
      for (var i = fromIndex; i < endIndex; i++)
        _recordKey(
          owner,
          resource,
          parseStringValue((entries[i] as Map)['id']),
        ),
      for (final id in undated) _recordKey(owner, resource, id),
    ];
    if (keys.isEmpty) return const [];
    final snapshots = await _records.records(keys).get(database);
    return List.unmodifiable([
      for (final snapshot in snapshots)
        if (snapshot?['data'] case final Map row)
          Map<String, dynamic>.unmodifiable(row),
    ]);
  }

  /// A single date-index snapshot drives both the memory rows and continuation.
  Future<Map<(String, String?), num>> ledgerTotals({
    required String owner,
    required String resource,
    required Iterable<({String accountId, String? currency})> accounts,
  }) async {
    if (!_isLedgerDetailResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    final requested = accounts.toSet().toList(growable: false);
    if (requested.isEmpty) return const {};
    final database = await _db;
    final values = <(String, String?), num>{};
    final missing = <(String, String?)>[];
    final keys = [
      for (final account in requested)
        _ledgerTotalKey(owner, resource, {
          'account_id': account.accountId,
          if (resource == 'accounting_detail')
            'currency': account.currency ?? '',
        })!,
    ];
    final rows = await _settings.records(keys).get(database);
    for (var i = 0; i < requested.length; i++) {
      final account = requested[i];
      final value = tryParseNumValue(rows[i]?['value']);
      final outputKey = (account.accountId, account.currency);
      if (value == null) {
        missing.add(outputKey);
      } else {
        values[outputKey] = value;
      }
    }
    if (missing.isEmpty) return Map.unmodifiable(values);

    final missingSet = missing.toSet();
    final details = await readOnlyMatchingRows(
      owner: owner,
      resource: resource,
      matches: (detail) {
        final key = (
          parseStringValue(detail['account_id']),
          resource == 'accounting_detail'
              ? parseStringValue(detail['currency'])
              : null,
        );
        return missingSet.contains(key);
      },
    );
    for (final key in missing) {
      values[key] = 0;
    }
    for (final detail in details) {
      final key = (
        parseStringValue(detail['account_id']),
        resource == 'accounting_detail'
            ? parseStringValue(detail['currency'])
            : null,
      );
      if (!missingSet.contains(key)) continue;
      values[key] = values[key]! + _ledgerValue(resource, detail['value']);
    }
    await database.transaction((transaction) async {
      for (final key in missing) {
        final settingKey = _ledgerTotalKey(owner, resource, {
          'account_id': key.$1,
          if (resource == 'accounting_detail') 'currency': key.$2 ?? '',
        });
        await _settings.record(settingKey!).put(transaction, {
          'value': values[key],
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
    });
    return Map.unmodifiable(values);
  }

  /// Returns daily aggregates for one ledger account. Existing data is
  /// filtered to the requested account once; later writes maintain the index.
  Future<({num total, List<Map<String, dynamic>> rows, Object revision})>
  ledgerStatistics({
    required String owner,
    required String resource,
    required String accountId,
    String? currency,
    required DateTime now,
    required bool history,
    bool Function()? shouldContinue,
  }) async {
    if (!_isLedgerDetailResource(resource) || accountId.isEmpty) {
      throw ArgumentError('Invalid ledger statistics scope');
    }
    final scope = <String, Object?>{
      'account_id': accountId,
      if (resource == 'accounting_detail' && currency != null)
        'currency': currency,
      if (resource == 'accounting_detail' && currency == null)
        '_all_currencies': true,
    };
    final key = _ledgerStatisticsKey(owner, resource, scope)!;
    final database = await _db;
    var cached = await _settings.record(key).get(database);
    if (cached?['version'] != 1 || cached?['days'] is! Map) {
      final details = await readOnlyMatchingRows(
        owner: owner,
        resource: resource,
        matches: (row) =>
            parseStringValue(row['account_id']) == accountId &&
            (resource != 'accounting_detail' ||
                currency == null ||
                parseStringValue(row['currency']) == currency),
      );
      num total = 0;
      final days = <String, Map<String, Object?>>{};
      for (final detail in details) {
        if (shouldContinue?.call() == false) {
          return (
            total: 0 as num,
            rows: const <Map<String, dynamic>>[],
            revision: Object(),
          );
        }
        final value = _ledgerValue(resource, detail['value']);
        total += value;
        final date = tryParseDateTimeValue(detail['date'], toLocal: true);
        if (date == null) continue;
        final token = _dayToken(date);
        final day = days[token] ?? const {'count': 0, 'value': 0};
        days[token] = {
          'count': parseIntValue(day['count']) + 1,
          'value': parseNumValue(day['value']) + value,
        };
      }
      cached = <String, Object?>{
        'version': 1,
        'total': total,
        'days': days,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await _settings.record(key).put(database, cached);
    }
    final days = Map<String, dynamic>.from(cached!['days'] as Map);
    final monthPrefix =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-';
    final tokens =
        days.keys
            .where((token) => history || token.startsWith(monthPrefix))
            .toList()
          ..sort();
    return (
      total: parseNumValue(cached['total']),
      rows: List<Map<String, dynamic>>.unmodifiable([
        for (final token in tokens)
          {
            'account_id': accountId,
            'date': '${token}T12:00:00',
            'value': parseNumValue((days[token] as Map)['value']),
            if (resource == 'accounting_detail' && currency != null)
              'currency': currency,
          },
      ]),
      revision: cached['updated_at'] ?? cached,
    );
  }

  /// Returns one local ledger day's total and newest rows from a persistent
  /// index. Existing installs scan the detail resource once for a missing day;
  /// later writes maintain the index in the same transaction as the record.
  Future<({num total, List<Map<String, dynamic>> rows})> ledgerDaySummary({
    required String owner,
    required String resource,
    required String accountId,
    required DateTime day,
    String? currency,
    int previewLimit = 5,
  }) async {
    if (!_isLedgerDetailResource(resource)) {
      throw ArgumentError.value(resource, 'resource');
    }
    if (previewLimit < 0) {
      throw ArgumentError.value(previewLimit, 'previewLimit');
    }
    final probe = <String, Object?>{
      'account_id': accountId,
      'date': day.toIso8601String(),
      if (resource == 'accounting_detail') 'currency': currency ?? '',
    };
    final key = _ledgerDayKey(owner, resource, probe)!;
    final database = await _db;
    var cached = await _settings.record(key).get(database);
    if (tryParseNumValue(cached?['value']) == null ||
        cached?['entries'] is! List) {
      cached = await database.transaction((transaction) async {
        final existing = await _settings.record(key).get(transaction);
        if (tryParseNumValue(existing?['value']) != null &&
            existing?['entries'] is List) {
          return existing;
        }
        final token = _dayToken(day);
        num total = 0;
        final entries = <Map<String, dynamic>>[];
        final snapshots = await _records.find(
          transaction,
          finder: Finder(
            filter: Filter.and([
              Filter.equals('owner', owner.toLowerCase()),
              Filter.equals('resource', resource),
            ]),
          ),
        );
        for (final snapshot in snapshots) {
          final data = snapshot.value['data'];
          if (data is! Map ||
              parseStringValue(data['account_id']) != accountId ||
              (resource == 'accounting_detail' &&
                  parseStringValue(data['currency']) != (currency ?? ''))) {
            continue;
          }
          final date = tryParseDateTimeValue(data['date'], toLocal: true);
          if (date == null || _dayToken(date) != token) continue;
          total += _ledgerValue(resource, data['value']);
          entries.add({
            'id': parseStringValue(snapshot.value['id']),
            'date': parseStringValue(data['date']),
          });
        }
        entries.sort((left, right) {
          final byDate = parseStringValue(
            right['date'],
          ).compareTo(parseStringValue(left['date']));
          return byDate != 0
              ? byDate
              : parseStringValue(
                  left['id'],
                ).compareTo(parseStringValue(right['id']));
        });
        final built = <String, Object?>{
          'value': total,
          'entries': entries,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        };
        await _settings.record(key).put(transaction, built);
        return built;
      });
    }
    final total = tryParseNumValue(cached?['value']) ?? 0;
    final ids = (cached?['entries'] as List? ?? const [])
        .take(previewLimit)
        .map((entry) => parseStringValue((entry as Map)['id']))
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    final rows = <Map<String, dynamic>>[];
    for (final id in ids) {
      final snapshot = await _records
          .record(_recordKey(owner, resource, id))
          .get(database);
      final data = snapshot?['data'];
      if (data is Map) {
        rows.add(Map<String, dynamic>.unmodifiable(data));
      }
    }
    return (total: total, rows: List<Map<String, dynamic>>.unmodifiable(rows));
  }
}
