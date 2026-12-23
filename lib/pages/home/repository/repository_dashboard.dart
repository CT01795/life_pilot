import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_bootstrap.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_city.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_recommendations.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_schedule_query.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/recommended_event.dart';
import 'package:life_pilot/pages/home/model/place/recommended_place.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/in_flight_read_pool.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/service/network_availability.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

typedef _RecommendationCities = ({
  List<DashboardCity> events,
  List<DashboardCity> places,
});

class _RecommendationCityCacheEntry {
  const _RecommendationCityCacheEntry(this.value, this.expiresAt);

  final _RecommendationCities value;
  final DateTime expiresAt;
}

class DashboardRepository {
  DashboardRepository({LocalDataStore? localStore})
    : _localStore = localStore ?? LocalDataStore.instance;

  final LocalDataStore _localStore;
  static const _recommendationCityTtl = Duration(minutes: 2);
  static final _recommendationCityReads =
      InFlightReadPool<String, _RecommendationCities>();
  static final _recommendationCityCache =
      <String, _RecommendationCityCacheEntry>{};
  static int _recommendationCityRevision = 0;

  String? get _localOwner => supabase.auth.currentUser?.email?.toLowerCase();

  Future<bool> get _storesLocally async {
    final owner = _localOwner;
    return owner != null &&
        await _localStore.preferredLocation(owner) == DataStorageLocation.local;
  }

  Future<void> _requireNetworkForLocalCloudContent() async {
    if (await _storesLocally && !await hasNetworkConnection()) {
      throw StateError('Network is unavailable for cloud content.');
    }
  }

  Future<List<CalendarEvent>> loadTodayEvents(String account) async {
    final query = ModelDashboardScheduleQuery(DateTime.now());
    final localOwner = _localOwner;
    if (localOwner != null && await _storesLocally) {
      final rows = await _localStore.calendarRowsInRange(
        owner: localOwner,
        resource: TableNames.calendarEvents,
        start: query.reviewStart,
        end: query.rangeEnd,
      );
      return query.selectLocal(
        rows.where((row) {
          final owner = normalizeStringValue(row[Fields.account]);
          return owner.isEmpty || owner == normalizeStringValue(localOwner);
        }),
      );
    }

    final result = await supabase
        .from(TableNames.calendarEvents)
        .select(
          'id,name,start_date,start_time,end_date,end_time,country,city,location,'
          'type,is_free,master_url,is_completed,account',
        )
        .eq('is_completed', false)
        .lt('start_date', query.rangeEnd.toUtc().toIso8601String())
        .or(
          'end_date.gte.${query.reviewStart.toUtc().toIso8601String()},'
          'and(end_date.is.null,start_date.gte.${query.reviewStart.toUtc().toIso8601String()})',
        );

    // Calendar SELECT policies expose only the owner and accepted shares.
    final events = query.decodeRows([
      for (final row in result)
        {
          ...row,
          'is_shared':
              normalizeStringValue(row[Fields.account]) !=
              normalizeStringValue(account),
        },
    ]);
    return events
        .where((event) {
          final boundary = event.endDate ?? event.startDate;
          return !event.isShared ||
              boundary == null ||
              !boundary.isBefore(query.today);
        })
        .toList(growable: false);
  }

  Future<CalendarEvent> loadCalendarEventDetail({
    required CalendarEvent summary,
    required String account,
  }) async {
    Map<String, dynamic>? row;
    if (await _storesLocally) {
      row = await _localStore.readOnlyRow(
        owner: account,
        resource: TableNames.calendarEvents,
        id: summary.id,
      );
    } else {
      final result = await supabase
          .from(TableNames.calendarEvents)
          .select(
            'id,name,start_date,start_time,end_date,end_time,country,city,'
            'location,type,description,master_url,sub_events,'
            'is_completed,account',
          )
          .eq(Fields.id, summary.id)
          .maybeSingle();
      if (result != null) row = Map<String, dynamic>.from(result);
    }
    if (row == null) throw StateError('Calendar event is unavailable.');
    return CalendarEvent.fromJson({...row, 'is_shared': summary.isShared});
  }

  Future<CalendarCompletionStatus> completeEvent({
    required String id,
    required String account,
  }) async {
    final user = supabase.auth.currentUser;
    void assertCurrent() {
      if (user == null ||
          user.email?.toLowerCase() != account.toLowerCase() ||
          user.id != supabase.auth.currentUser?.id) {
        throw StateError('Calendar completion account changed');
      }
    }

    assertCurrent();
    final local = await _storesLocally;
    assertCurrent();
    if (local) {
      return _localStore.completeCalendarOnce(
        owner: account,
        id: id,
        assertCurrent: assertCurrent,
      );
    }
    final updated = await supabase
        .from(TableNames.calendarEvents)
        .update({'is_completed': true})
        .eq(Fields.id, id)
        .eq(Fields.account, account)
        // IS NOT TRUE includes older rows with NULL. Keep this as a direct
        // filter: the hosted PATCH fails to resolve this column in an OR group.
        .not('is_completed', 'is', true)
        .select(Fields.id);
    assertCurrent();
    if (updated.length == 1 && updated.single[Fields.id] == id) {
      return CalendarCompletionStatus.completedNow;
    }
    if (updated.isNotEmpty) {
      throw StateError('Unexpected rows from calendar completion');
    }
    final existing = await supabase
        .from(TableNames.calendarEvents)
        .select('is_completed')
        .eq(Fields.id, id)
        .eq(Fields.account, account)
        .maybeSingle();
    assertCurrent();
    if (existing == null) return CalendarCompletionStatus.notFound;
    if (existing['is_completed'] == true) {
      return CalendarCompletionStatus.alreadyCompleted;
    }
    throw StateError('Calendar completion was not confirmed');
  }

  //=====================================================================================================
  Future<DashboardBootstrap> loadDashboardBootstrap({
    required String account,
  }) async {
    if (await _storesLocally) {
      final row = await _localStore.readOnlyRow(
        owner: account,
        resource: TableNames.dashboardSetting,
        id: account.toLowerCase(),
      );
      if (row != null) {
        final saved = DashboardSetting.fromJson(row);
        if (saved.accountingAccountId != null || saved.pointAccountId != null) {
          return DashboardBootstrap(setting: saved);
        }
      }
      return DashboardBootstrap(
        setting: await _recoverLocalDashboardSetting(account),
      );
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1);
    final result =
        await _withoutLedgerPreview('get_or_create_my_dashboard_core_v2', {
          'p_expected_email': account,
          'p_month_start': monthStart.toUtc().toIso8601String(),
          'p_month_end': monthEnd.toUtc().toIso8601String(),
          'p_day_start': start.toUtc().toIso8601String(),
          'p_day_end': start
              .add(const Duration(days: 1))
              .toUtc()
              .toIso8601String(),
        }, deferShared: true);
    if (result is! Map ||
        result['setting'] is! Map ||
        result['today_events'] is! List ||
        result['shared_ledgers'] is! List) {
      throw const FormatException('Invalid dashboard bootstrap response');
    }
    final sharedLedgers = List<Map<String, dynamic>>.unmodifiable(
      (result['shared_ledgers'] as List).map(
        (row) => Map<String, dynamic>.unmodifiable(row as Map),
      ),
    );
    final todayEvents = ModelDashboardScheduleQuery(now).decodeRows(
      (result['today_events'] as List).map(
        (row) => Map<String, dynamic>.from(row as Map),
      ),
    );
    final setting = DashboardSetting.fromJson(
      Map<String, dynamic>.from(result['setting'] as Map),
    );
    return DashboardBootstrap(
      setting: setting,
      todayEvents: todayEvents,
      accounting: setting.accountingAccountId?.isNotEmpty == true
          ? _decodeAccountingSummary(result['accounting'])
          : null,
      points: setting.pointAccountId?.isNotEmpty == true
          ? _decodePointSummary(result['points'])
          : null,
      sharedLedgers: sharedLedgers,
    );
  }

  Future<DashboardSetting> _recoverLocalDashboardSetting(String account) async {
    // Local mode must remain independent from Supabase. If the transferred
    // dashboard setting is incomplete, rebuild it from local account rows.
    final accounts = await Future.wait([
      _localStore.defaultAccount(
        owner: account,
        resource: TableNames.accountingAccount,
      ),
      _localStore.defaultAccount(
        owner: account,
        resource: TableNames.pointRecordAccount,
      ),
    ]);
    final setting = DashboardSetting.fromLocalAccounts(
      accountingAccounts: [if (accounts[0] != null) accounts[0]!],
      pointAccounts: [if (accounts[1] != null) accounts[1]!],
    );
    await _localStore.put(
      owner: account,
      resource: TableNames.dashboardSetting,
      id: account.toLowerCase(),
      data: {Fields.account: account, ...setting.toJson()},
    );
    return setting;
  }

  Future<void> saveDashboardSetting({
    required String account,
    required DashboardSetting setting,
  }) async {
    if (await _storesLocally) {
      await _localStore.put(
        owner: account,
        resource: TableNames.dashboardSetting,
        id: account.toLowerCase(),
        data: {Fields.account: account, ...setting.toJson()},
      );
      return;
    }
    await supabase.from(TableNames.dashboardSetting).upsert({
      Fields.account: account,
      ...setting.toJson(),
    });
  }

  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async =>
      (await _loadRecommendationCards(eventCity: city)).events;

  Future<({List<RecommendedEvent> events, List<RecommendedPlace> places})>
  _loadRecommendationCards({String? eventCity, String? placeCity}) async {
    await _requireNetworkForLocalCloudContent();
    final result = await supabase.rpc(
      'get_home_recommendation_cards',
      params: {
        'p_event_city': eventCity,
        'p_place_city': placeCity,
        'p_limit': 5,
      },
    );
    if (result is! Map ||
        result['events'] is! List ||
        result['places'] is! List) {
      throw const FormatException('Invalid home recommendation cards');
    }
    return (
      events: ModelDashboardRecommendations.events(
        (result['events'] as List).cast<Map<String, dynamic>>(),
      ),
      places: ModelDashboardRecommendations.places(
        (result['places'] as List).cast<Map<String, dynamic>>(),
      ),
    );
  }

  Future<({List<DashboardCity> events, List<DashboardCity> places})>
  loadRecommendationCityCounts() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) throw StateError('Authentication required');
    final revision = _recommendationCityRevision;
    bool current() =>
        supabase.auth.currentUser?.id == userId &&
        revision == _recommendationCityRevision;
    await _requireNetworkForLocalCloudContent();
    if (!current()) {
      throw StateError('Recommendation city request was invalidated');
    }
    final cached = _recommendationCityCache[userId];
    if (cached != null && DateTime.now().isBefore(cached.expiresAt)) {
      return cached.value;
    }
    return _recommendationCityReads.read(userId, () async {
      final cachedInside = _recommendationCityCache[userId];
      if (cachedInside != null &&
          DateTime.now().isBefore(cachedInside.expiresAt)) {
        return cachedInside.value;
      }
      final result = await supabase.rpc('get_home_recommendation_city_counts');
      if (result is! Map) {
        throw const FormatException('Invalid recommendation city counts');
      }
      List<DashboardCity> decode(Object? value) => (value as List? ?? const [])
          .map((row) => DashboardCity.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false);
      final value = (
        events: decode(result['events']),
        places: decode(result['places']),
      );
      if (!current()) {
        throw StateError('Recommendation city request was invalidated');
      }
      _recommendationCityCache[userId] = _RecommendationCityCacheEntry(
        value,
        DateTime.now().add(_recommendationCityTtl),
      );
      return value;
    });
  }

  void invalidateRecommendationCityCounts() {
    // This is called only by an explicit user refresh. Clearing the small
    // process cache avoids consulting auth again and also prevents a recently
    // switched account from retaining stale city counts.
    _recommendationCityRevision++;
    _recommendationCityReads.invalidate();
    _recommendationCityCache.clear();
  }

  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) async =>
      (await _loadRecommendationCards(placeCity: city)).places;

  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) async {
    if (accountId.isEmpty) return const AccountingDashboardSummary.empty();
    final localOwner = _localOwner;
    if (localOwner != null && await _storesLocally) {
      final account = await _localStore.readOnlyRow(
        owner: localOwner,
        resource: TableNames.accountingAccount,
        id: accountId,
      );
      if (account == null || account[Fields.isValid] != true) {
        return const AccountingDashboardSummary.empty();
      }
      final currency = parseStringValue(
        account['main_currency'],
        fallback: 'TWD',
      );
      final todayTotal = await _todayLocalTotal(
        owner: localOwner,
        resource: TableNames.accountingDetail,
        accountId: accountId,
        currency: currency,
      );
      return AccountingDashboardSummary(
        total: parseNumValue(account['balance']),
        todayTotal: todayTotal,
        currency: currency,
      );
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final result =
        await _withoutLedgerPreview('get_my_dashboard_ledger_summary', {
          'p_kind': 'accounting',
          'p_account_id': accountId,
          'p_day_start': start.toUtc().toIso8601String(),
          'p_day_end': end.toUtc().toIso8601String(),
        });
    return _decodeAccountingSummary(result);
  }

  AccountingDashboardSummary _decodeAccountingSummary(Object? result) {
    if (result == null) return const AccountingDashboardSummary.empty();
    final row = Map<String, dynamic>.from(result as Map);
    return AccountingDashboardSummary(
      total: parseNumValue(row['total']),
      todayTotal: parseNumValue(row['today_total']),
      currency: parseStringValue(row['currency'], fallback: 'TWD'),
    );
  }

  Future<PointDashboardSummary> loadPointSummary({
    required String accountId,
  }) async {
    if (accountId.isEmpty) return const PointDashboardSummary.empty();
    final localOwner = _localOwner;
    if (localOwner != null && await _storesLocally) {
      final account = await _localStore.readOnlyRow(
        owner: localOwner,
        resource: TableNames.pointRecordAccount,
        id: accountId,
      );
      if (account == null || account[Fields.isValid] != true) {
        return const PointDashboardSummary.empty();
      }
      final todayTotal = await _todayLocalTotal(
        owner: localOwner,
        resource: TableNames.pointRecordDetail,
        accountId: accountId,
      );
      return PointDashboardSummary(
        total: parseIntValue(account['points']),
        todayTotal: todayTotal.toInt(),
      );
    }
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    final result =
        await _withoutLedgerPreview('get_my_dashboard_ledger_summary', {
          'p_kind': 'points',
          'p_account_id': accountId,
          'p_day_start': start.toUtc().toIso8601String(),
          'p_day_end': end.toUtc().toIso8601String(),
        });
    return _decodePointSummary(result);
  }

  Future<List<IncomeExpenseItem>> loadAccountingPreview(
    String accountId,
  ) async => (await _loadLedgerPreview(
    accountId,
    points: false,
  )).map(IncomeExpenseItem.fromJson).toList(growable: false);

  Future<List<PointRecordItem>> loadPointsPreview(String accountId) async =>
      (await _loadLedgerPreview(
        accountId,
        points: true,
      )).map(PointRecordItem.fromJson).toList(growable: false);

  Future<List<Map<String, dynamic>>> _loadLedgerPreview(
    String accountId, {
    required bool points,
  }) async {
    if (accountId.isEmpty) return const [];
    final owner = _localOwner;
    if (owner != null && await _storesLocally) {
      final account = await _localStore.readOnlyRow(
        owner: owner,
        resource: points
            ? TableNames.pointRecordAccount
            : TableNames.accountingAccount,
        id: accountId,
      );
      if (account == null || account[Fields.isValid] != true) return const [];
      final result = await _localStore.ledgerDaySummary(
        owner: owner,
        resource: points
            ? TableNames.pointRecordDetail
            : TableNames.accountingDetail,
        accountId: accountId,
        currency: points
            ? null
            : parseStringValue(account['main_currency'], fallback: 'TWD'),
        day: DateTime.now(),
      );
      return result.rows;
    }
    final now = DateTime.now();
    final result = await supabase.rpc(
      'get_my_dashboard_ledger_preview',
      params: {
        'p_kind': points ? 'points' : 'accounting',
        'p_account_id': accountId,
        'p_day_start': DateTime(
          now.year,
          now.month,
          now.day,
        ).toUtc().toIso8601String(),
        'p_day_end': DateTime(
          now.year,
          now.month,
          now.day + 1,
        ).toUtc().toIso8601String(),
      },
    );
    return [
      for (final row in result as List) Map<String, dynamic>.from(row as Map),
    ];
  }

  PointDashboardSummary _decodePointSummary(Object? result) {
    if (result == null) return const PointDashboardSummary.empty();
    final row = Map<String, dynamic>.from(result as Map);
    return PointDashboardSummary(
      total: parseIntValue(row['total']),
      todayTotal: parseIntValue(row['today_total']),
    );
  }

  Future<Object?> _withoutLedgerPreview(
    String rpc,
    Map<String, dynamic> params, {
    bool deferShared = false,
  }) async {
    if (deferShared) {
      try {
        return await supabase.rpc(
          rpc,
          params: {
            ...params,
            'p_include_preview': false,
            'p_include_shared_preview': false,
          },
        );
      } on PostgrestException catch (error) {
        if (error.code != 'PGRST202') rethrow;
      }
    }
    try {
      return await supabase.rpc(
        rpc,
        params: {...params, 'p_include_preview': false},
      );
    } on PostgrestException catch (error) {
      // Older deployments still return totals; discard their inline previews.
      if (error.code != 'PGRST202') rethrow;
      return await supabase.rpc(rpc, params: params);
    }
  }

  Future<num> _todayLocalTotal({
    required String owner,
    required String resource,
    required String accountId,
    String? currency,
  }) async {
    final summary = await _localStore.ledgerDaySummary(
      owner: owner,
      resource: resource,
      accountId: accountId,
      day: DateTime.now(),
      currency: currency,
      previewLimit: 0,
    );
    return summary.total;
  }
}
