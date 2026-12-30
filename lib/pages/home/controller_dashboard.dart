import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';

import 'package:life_pilot/apps/config_app.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_bootstrap.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_city.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_upcoming_schedule.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_today_life_overview.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_state.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/utils/provider_locale.dart';
import 'package:life_pilot/utils/logger.dart';

enum DashboardSection {
  todaySchedule,
  recommendEvents,
  recommendPlaces,
  accounting,
  points,
}

/// Coordinates dashboard requests and presentation state. Data structures live
/// in model/dashboard; persistence remains in DashboardRepository.
class ControllerDashboard extends SafeChangeNotifier {
  final quickEntry = ControllerHomeQuickEntry();
  final DashboardRepository repository;
  final ProviderLocale localeProvider;
  int _accountGeneration = 0;
  int get scopeRevision => _accountGeneration;
  String? _activeAccount;
  Future<DashboardBootstrap>? _settingsLoad;
  int _settingsRequest = 0;
  Future<void>? _settingsSaveTail;

  ControllerDashboard({
    required this.repository,
    required this.localeProvider,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  final Map<DashboardSection, int> _sectionLoadingCounts = {};
  final Map<DashboardSection, int> _retryRequests = {};
  final Set<DashboardSection> _failedSections = {};
  int _recommendEventRequest = 0;
  int _recommendPlaceRequest = 0;
  int _accountingRequest = 0;
  int _pointsRequest = 0;
  int _todayScheduleRequest = 0;
  final _eventCompletions = <(int, String), Future<CalendarCompletionStatus>>{};
  final _eventDetails = <String, Future<CalendarEvent>>{};
  final _expandedLedgers = <bool>{};
  final _previewLoads =
      <bool, ((String, String, DateTime), int, RefreshRequestCoordinator)>{};
  final _ledgerPreviews =
      <
        bool,
        ({
          (String, String, DateTime) scope,
          int request,
          Object token,
          DashboardLedgerStatus status,
          bool ready,
          List<DashboardLedgerRow> rows,
        })
      >{};

  bool isLoading(DashboardSection section) =>
      (_sectionLoadingCounts[section] ?? 0) > 0;

  void _beginLoading(Iterable<DashboardSection> sections) {
    for (final section in sections) {
      _sectionLoadingCounts.update(
        section,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
  }

  void _endLoading(Iterable<DashboardSection> sections) {
    for (final section in sections) {
      final remaining = (_sectionLoadingCounts[section] ?? 1) - 1;
      if (remaining <= 0) {
        _sectionLoadingCounts.remove(section);
      } else {
        _sectionLoadingCounts[section] = remaining;
      }
    }
  }

  bool hasFailed(DashboardSection section) => _failedSections.contains(section);

  DashboardState _state = DashboardState.empty();
  bool _scheduleReady = false;

  TodayLifeOverview get todayOverview => (
    events: _state.todayEvents,
    scheduleReady: _scheduleReady,
    scheduleLoading: isLoading(DashboardSection.todaySchedule),
    accounting: _overviewLedger(points: false),
    points: _overviewLedger(points: true),
    currency: sharedLedger(points: false) == null
        ? _state.accountingCurrency
        : sharedToday(points: false)?['currency']?.toString() ?? '',
  );

  TodayLedgerOverview _overviewLedger({required bool points}) {
    final shared = sharedLedger(points: points) != null;
    final hasAccount = shared || _selectedLedgerId(points) != null;
    final ready = _ledgerSummaryRevisions[points] != null;
    final total = shared
        ? num.tryParse('${sharedToday(points: points)?['today']}')
        : ready && hasAccount
        ? (points ? _state.todayPointsTotal : _state.todayAccountingTotal)
        : null;
    return (
      hasAccount: hasAccount,
      ready: shared ? total != null : ready,
      loading: isLoading(_ledgerSection(points)),
      total: total,
    );
  }

  DashboardState get state => _state;

  DashboardSetting _setting = DashboardSetting(
    recommendEventCity: '台北',
    recommendPlaceCity: '台北',
    language: Locales.zh,
  );

  DashboardSetting get setting => _setting;

  final _sharedLedgers = <bool, ({String id, String name})>{};
  final _sharedSummaries = <bool, Future<SharedLedgerHomeSnapshot>>{};
  final _sharedPreviewScopes = <bool, (String, DateTime)>{};
  final _sharedReads = <bool, RefreshRequestCoordinator>{};
  final _sharedReadRevisions = <bool, int>{};
  final _sharedToday = <bool, Map<String, dynamic>>{};
  final _sharedHomeEntries = <bool, List<Map<String, dynamic>>>{};
  final _sharedHomeLoading = <bool>{};
  final _sharedHomeFailed = <bool>{};
  ({
    Map<String, dynamic>? totals,
    List<Map<String, dynamic>>? entries,
    bool loading,
    bool failed,
  })
  sharedHomeCard({required bool points}) => (
    totals: _sharedToday[points],
    entries: _sharedHomeEntries[points],
    loading: _sharedHomeLoading.contains(points),
    failed: _sharedHomeFailed.contains(points),
  );
  Map<String, dynamic>? sharedToday({required bool points}) =>
      _sharedToday[points];
  final _sharing = ServiceLedgerSharing();
  bool _sharedRestored = false;
  bool _includeCloudShares = true;
  Future<void>? _sharedRestore;
  int _sharedSelectionRevision = 0;

  Future<SharedLedgerHomeSnapshot>? sharedSummary({required bool points}) =>
      _sharedSummaries[points];

  Future<void> refreshSharedSummary({required bool points, bool force = true}) {
    final id = _sharedLedgers[points]?.id;
    if (id == null || notifierDisposed) return Future<void>.value();
    final loads = _sharedReads.putIfAbsent(
      points,
      RefreshRequestCoordinator.new,
    );
    if (force) {
      _sharedReadRevisions.update(
        points,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return loads.run(() async {
      if (notifierDisposed ||
          !identical(_sharedReads[points], loads) ||
          _sharedLedgers[points]?.id != id) {
        return;
      }
      await _readSharedSummary(points, id, force: force);
    }, force: force);
  }

  Future<void> _readSharedSummary(
    bool points,
    String id, {
    required bool force,
  }) async {
    final revision = _sharedReadRevisions[points];
    final expanded = isLedgerExpanded(points: points);
    final date = _now();
    if (expanded) {
      _sharedPreviewScopes[points] = (
        id,
        DateTime(date.year, date.month, date.day),
      );
    } else {
      _sharedPreviewScopes.remove(points);
    }
    final future = Future<SharedLedgerHomeSnapshot>.sync(
      () => expanded
          ? _sharing.homePreview(id, force: force)
          : _sharing.homeTotals(id),
    );
    _sharedSummaries[points] = future;
    _sharedHomeLoading.add(points);
    _sharedHomeFailed.remove(points);
    bool current() =>
        !notifierDisposed &&
        revision == _sharedReadRevisions[points] &&
        identical(_sharedSummaries[points], future);
    notifyListeners();
    try {
      final snapshot = await future;
      if (current()) {
        _sharedToday[points] = snapshot.totals;
        if (expanded) _sharedHomeEntries[points] = snapshot.entries;
      }
    } catch (error) {
      if (current()) {
        if (error is StateError ||
            (error is PostgrestException &&
                const {
                  '42501',
                  'PGRST301',
                  'PGRST302',
                  'PGRST303',
                }.contains(error.code))) {
          _sharedToday.remove(points);
          _sharedHomeEntries.remove(points);
        }
        _sharedHomeFailed.add(points);
        _sharedPreviewScopes.remove(points);
      }
    }
    if (current()) {
      _sharedHomeLoading.remove(points);
      notifyListeners();
    }
  }

  ({String id, String name})? sharedLedger({required bool points}) =>
      _sharedLedgers[points];

  Future<void> selectSharedLedger({
    required bool points,
    required ({String id, String name})? selection,
  }) async {
    if (!_includeCloudShares) return;
    final account = _activeAccount;
    if (account == null) return;
    final generation = _accountGeneration;
    await _sharedRestore;
    if (!_isCurrentRequest(account, generation) ||
        _sharedLedgers[points] == selection) {
      return;
    }
    final previous = _sharedLedgers[points];
    ++_sharedSelectionRevision;
    final id = selection?.id ?? previous?.id;
    if (id != null) await _sharing.setHomeLink(id, selection != null);
    if (!_isCurrentRequest(account, generation)) return;
    _sharedReads.remove(points);
    _sharedReadRevisions.remove(points);
    _sharedToday.remove(points);
    _sharedHomeEntries.remove(points);
    _sharedHomeLoading.remove(points);
    _sharedHomeFailed.remove(points);
    _sharedPreviewScopes.remove(points);
    _sharedSummaries.remove(points);
    _ledgerPreviews.remove(points);
    _previewLoads.remove(points);
    if (selection == null) {
      _sharedLedgers.remove(points);
      _sharedSummaries.remove(points);
      _refreshExpandedLedgerPreview(points: points);
      notifyListeners();
    } else {
      _sharedLedgers[points] = selection;
      unawaited(refreshSharedSummary(points: points, force: false));
    }
  }

  Future<void> _restoreSharedLedgers(
    String account,
    int generation,
    List<Map<String, dynamic>> links,
  ) async {
    if (!_includeCloudShares || _sharedRestored) return;
    _sharedRestored = true;
    final revision = _sharedSelectionRevision;
    try {
      if (!_isCurrentRequest(account, generation) ||
          revision != _sharedSelectionRevision) {
        return;
      }
      for (final row in links) {
        final id = row['share_id'];
        final kind = row['kind'];
        if (id is! String || (kind != 'accounting' && kind != 'points')) {
          continue;
        }
        final points = kind == 'points';
        _sharedLedgers[points] = (
          id: id,
          name: row['account_name']?.toString() ?? '',
        );
        _applySharedSnapshot(points, row);
        _loadExpandedSharedPreview(points);
      }
      notifyListeners();
    } catch (_) {
      if (_isCurrentRequest(account, generation)) _sharedRestored = false;
    }
  }

  void _applySharedSnapshot(bool points, Map<String, dynamic> row) {
    final raw = row['snapshot'];
    if (raw is! Map || raw['totals'] is! Map || raw['entries'] is! List) {
      throw const FormatException('Invalid shared ledger bootstrap');
    }
    final snapshot = (
      totals: Map<String, dynamic>.unmodifiable(raw['totals'] as Map),
      entries: const <Map<String, dynamic>>[],
    );
    _sharedReads.remove(points);
    _sharedPreviewScopes.remove(points);
    _sharedSummaries[points] = Future.value(snapshot);
    _sharedToday[points] = snapshot.totals;
    _sharedHomeLoading.remove(points);
    _sharedHomeFailed.remove(points);
  }

  List<DashboardCity> _eventCities = [];
  bool _recommendationCitiesLoaded = false;

  List<DashboardCity> get eventCities => _eventCities;

  List<DashboardCity> _placeCities = [];
  RefreshRequestCoordinator _allCityRequests = RefreshRequestCoordinator();
  int _cityRequest = 0;

  List<DashboardCity> get placeCities => _placeCities;

  void switchAccount(String? account, {bool includeCloudShares = true}) {
    quickEntry.resetSelections();
    _includeCloudShares = includeCloudShares;
    _sharedLedgers.clear();
    _sharedSummaries.clear();
    _sharedPreviewScopes.clear();
    _sharedReads.clear();
    _sharedReadRevisions.clear();
    _sharedToday.clear();
    _sharedHomeEntries.clear();
    _sharedHomeLoading.clear();
    _sharedHomeFailed.clear();
    _sharedRestored = false;
    _sharedRestore = null;
    _sharedSelectionRevision++;
    _accountGeneration++;
    _eventCompletions.clear();
    _eventDetails.clear();
    _ledgerPreviews.clear();
    _previewLoads.clear();
    _expandedLedgers.clear();
    _ledgerSummaryRevisions.clear();
    _activeAccount = account;
    _settingsLoad = null;
    _settingsSaveTail = null;
    _state = DashboardState.empty();
    _scheduleReady = false;
    _setting = DashboardSetting(
      recommendEventCity: '台北',
      recommendPlaceCity: '台北',
      language: localeProvider.locale.languageCode,
    );
    _eventCities = [];
    _placeCities = [];
    _recommendationCitiesLoaded = false;
    _allCityRequests = RefreshRequestCoordinator();
    _cityRequest++;
    _sectionLoadingCounts.clear();
    _failedSections.clear();
    notifyListeners();
  }

  Future<void> changeHomeLedgerSelection({
    required bool points,
    required Future<void> Function() save,
  }) => quickEntry.runSelection(
    points: points,
    onChanged: notifyListeners,
    save: save,
  );

  bool _isCurrentRequest(String account, int generation) =>
      !notifierDisposed &&
      _activeAccount == account &&
      _accountGeneration == generation;

  Future<CalendarEvent> loadCalendarEventDetail({
    required CalendarEvent summary,
    required String account,
  }) {
    final existing = _eventDetails[summary.id];
    if (existing != null) return existing;
    late final Future<CalendarEvent> request;
    request = repository
        .loadCalendarEventDetail(summary: summary, account: account)
        .whenComplete(() {
          if (identical(_eventDetails[summary.id], request)) {
            _eventDetails.remove(summary.id);
          }
        });
    _eventDetails[summary.id] = request;
    return request;
  }

  /// Recommendations need the saved city, not every dashboard summary.
  Future<void> waitForSettings({required String account}) async {
    final generation = _accountGeneration;
    while (_isCurrentRequest(account, generation)) {
      final pending = _settingsLoad ?? _loadSettings(account, generation);
      await pending;
      if (identical(pending, _settingsLoad)) return;
    }
  }

  Future<DashboardBootstrap> _loadSettings(String account, int generation) {
    final completion = Completer<DashboardBootstrap>();
    final request = completion.future;
    // Publish before repository callbacks can start a newer account/refresh.
    _settingsLoad = request;
    unawaited(
      _readSettings(account, generation, ++_settingsRequest).then<void>(
        (setting) => completion.complete(setting),
        onError: (Object error, StackTrace stack) =>
            completion.completeError(error, stack),
      ),
    );
    return request;
  }

  Future<DashboardBootstrap> _readSettings(
    String account,
    int generation,
    int request,
  ) async {
    var bootstrap = DashboardBootstrap(setting: _setting);
    try {
      if (!_isCurrentRequest(account, generation)) return bootstrap;
      bootstrap = await repository.loadDashboardBootstrap(account: account);
    } catch (error, stackTrace) {
      logger.e(
        'Could not load dashboard settings.',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (!_isCurrentRequest(account, generation) ||
        request != _settingsRequest) {
      return DashboardBootstrap(setting: _setting);
    }
    final previous = _setting;
    _setting = bootstrap.setting.copyWith(
      language: localeProvider.locale.languageCode,
    );
    if (previous.accountingAccountId != _setting.accountingAccountId) {
      _clearLedgerSummary(
        points: false,
        hasAccount: _setting.accountingAccountId != null,
        invalidateRequest: false,
      );
    }
    if (previous.pointAccountId != _setting.pointAccountId) {
      _clearLedgerSummary(
        points: true,
        hasAccount: _setting.pointAccountId != null,
        invalidateRequest: false,
      );
    }
    if (_includeCloudShares &&
        !_sharedRestored &&
        bootstrap.sharedLedgers != null) {
      _sharedRestore = _restoreSharedLedgers(
        account,
        generation,
        bootstrap.sharedLedgers!,
      );
    }
    notifyListeners();
    return bootstrap;
  }

  Future<void> loadRecommendationCities(
    String account, {
    bool forceRefresh = false,
  }) async {
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) return;
    if (_recommendationCitiesLoaded &&
        !forceRefresh &&
        !_allCityRequests.isRunning) {
      return;
    }
    final requests = _allCityRequests;
    if (forceRefresh && requests.isRunning) _cityRequest++;
    await requests.run(() async {
      if (!_isCurrentRequest(account, generation)) return;
      final request = ++_cityRequest;
      bool current() =>
          _isCurrentRequest(account, generation) && request == _cityRequest;
      try {
        if (forceRefresh) repository.invalidateRecommendationCityCounts();
        final cities = await repository.loadRecommendationCityCounts();
        if (!current()) return;
        _eventCities = cities.events;
        _placeCities = cities.places;
        _recommendationCitiesLoaded = true;
        notifyListeners();
      } catch (error, stackTrace) {
        if (!current()) return;
        logger.e(
          'Could not load recommendation cities.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }, force: forceRefresh);
  }

  Future<void> refreshCore({
    required String account,
    bool includePoints = true,
    bool refreshShared = false,
  }) async {
    final sections = [
      DashboardSection.todaySchedule,
      DashboardSection.accounting,
      if (includePoints) DashboardSection.points,
    ];
    final pendingSections = sections.toSet();
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) return;
    final scheduleRequest = ++_todayScheduleRequest;
    var accountingRequest = ++_accountingRequest;
    var pointsRequest = ++_pointsRequest;
    final accountingAtStart = _setting.accountingAccountId;
    final pointsAtStart = _setting.pointAccountId;
    final sharedAtStart = refreshShared ? Map.of(_sharedSummaries) : null;
    final sharedRevisions = refreshShared ? Map.of(_sharedReadRevisions) : null;
    final selectionRevision = _sharedSelectionRevision;
    _beginLoading(sections);
    _failedSections.removeAll(sections);
    notifyListeners();

    try {
      if (!_isCurrentRequest(account, generation)) return;
      final settingsRead = _loadSettings(account, generation);
      final bootstrap = await settingsRead;
      final setting = bootstrap.setting;
      if (!_isCurrentRequest(account, generation)) return;
      if (identical(settingsRead, _settingsLoad)) {
        if (accountingAtStart != setting.accountingAccountId &&
            accountingRequest != _accountingRequest) {
          accountingRequest = ++_accountingRequest;
        }
        if (includePoints &&
            pointsAtStart != setting.pointAccountId &&
            pointsRequest != _pointsRequest) {
          pointsRequest = ++_pointsRequest;
        }
      }

      final sharedFuture =
          sharedAtStart != null &&
              scheduleRequest == _todayScheduleRequest &&
              selectionRevision == _sharedSelectionRevision
          ? _refreshSelectedSharedLedgers(
              bootstrap.sharedLedgers,
              sharedAtStart,
              sharedRevisions!,
              includePoints: includePoints,
            )
          : Future<void>.value();
      final todayEventsFuture =
          _loadSection(
            DashboardSection.todaySchedule,
            scheduleRequest,
            () async =>
                bootstrap.todayEvents ??
                await repository.loadTodayEvents(account),
            pendingSections: pendingSections,
          ).then((todayEvents) {
            if (_isCurrentRequest(account, generation) &&
                scheduleRequest == _todayScheduleRequest &&
                todayEvents != null) {
              _state = _state.copyWith(todayEvents: todayEvents);
              _scheduleReady = true;
              notifyListeners();
            }
            return todayEvents;
          });

      final accountingFuture =
          _loadSection(
            DashboardSection.accounting,
            accountingRequest,
            () async =>
                bootstrap.accounting ??
                await repository.loadAccountingSummary(
                  accountId: setting.accountingAccountId ?? '',
                ),
            pendingSections: pendingSections,
          ).then((accounting) {
            if (_isCurrentRequest(account, generation) &&
                accountingRequest == _accountingRequest &&
                accounting != null) {
              _ledgerSummaryRevisions[false] = Object();
              _state = _state.copyWith(
                accountingTotal: accounting.total,
                todayAccountingTotal: accounting.todayTotal,
                accountingCurrency: accounting.currency,
              );
              _refreshExpandedLedgerPreview(points: false);
              notifyListeners();
            }
          });
      final pointsFuture = includePoints
          ? _loadSection(
              DashboardSection.points,
              pointsRequest,
              () async =>
                  bootstrap.points ??
                  await repository.loadPointSummary(
                    accountId: setting.pointAccountId ?? '',
                  ),
              pendingSections: pendingSections,
            ).then((points) {
              if (_isCurrentRequest(account, generation) &&
                  pointsRequest == _pointsRequest &&
                  points != null) {
                _ledgerSummaryRevisions[true] = Object();
                _state = _state.copyWith(
                  pointsTotal: points.total,
                  todayPointsTotal: points.todayTotal,
                );
                _refreshExpandedLedgerPreview(points: true);
                notifyListeners();
              }
            })
          : Future<void>.value();
      await Future.wait([
        todayEventsFuture,
        accountingFuture,
        pointsFuture,
        sharedFuture,
      ]);
    } finally {
      if (_isCurrentRequest(account, generation)) {
        _endLoading(pendingSections);
        notifyListeners();
      }
    }
  }

  /// Refreshes only date-sensitive sections, not recommendations or settings.
  Future<void> refreshForDayChange({
    required String account,
    required bool includePoints,
  }) async {
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) return;
    await _settingsLoad;
    await _sharedRestore;
    if (!_isCurrentRequest(account, generation)) return;

    Future<void> refreshLedger(bool points) {
      if (!_isCurrentRequest(account, generation)) return Future.value();
      if (sharedLedger(points: points) != null) {
        return refreshSharedSummary(points: points);
      }
      return retrySection(
        section: points ? DashboardSection.points : DashboardSection.accounting,
        account: account,
      );
    }

    await Future.wait([
      retrySection(section: DashboardSection.todaySchedule, account: account),
      refreshLedger(false),
      if (includePoints) refreshLedger(true),
    ]);
  }

  Future<void> _refreshSelectedSharedLedgers(
    List<Map<String, dynamic>>? links,
    Map<bool, Future<SharedLedgerHomeSnapshot>> previous,
    Map<bool, int> previousRevisions, {
    required bool includePoints,
  }) async {
    final pending = <Future<void>>[];
    for (final points in [false, if (includePoints) true]) {
      final id = _sharedLedgers[points]?.id;
      if (id == null ||
          !identical(previous[points], _sharedSummaries[points]) ||
          previousRevisions[points] != _sharedReadRevisions[points]) {
        continue;
      }
      final row = links?.where((row) => row['share_id'] == id).firstOrNull;
      if (row != null) {
        try {
          _applySharedSnapshot(points, row);
          if (isLedgerExpanded(points: points)) {
            pending.add(refreshSharedSummary(points: points, force: false));
          }
          continue;
        } on FormatException catch (error) {
          logger.w('Invalid shared ledger snapshot', error: error);
        }
      }
      pending.add(refreshSharedSummary(points: points));
    }
    await Future.wait(pending);
  }

  int _sectionRequest(DashboardSection section) => switch (section) {
    DashboardSection.todaySchedule => _todayScheduleRequest,
    DashboardSection.recommendEvents => _recommendEventRequest,
    DashboardSection.recommendPlaces => _recommendPlaceRequest,
    DashboardSection.accounting => _accountingRequest,
    DashboardSection.points => _pointsRequest,
  };

  Future<T?> _loadSection<T>(
    DashboardSection section,
    int request,
    Future<T> Function() loader, {
    required Set<DashboardSection> pendingSections,
  }) async {
    final generation = _accountGeneration;
    final account = _activeAccount;
    bool isCurrent() =>
        account != null &&
        _isCurrentRequest(account, generation) &&
        request == _sectionRequest(section);
    // A settings read may have outlived the refresh that requested it.
    // Do not start superseded section reads or publish their late failures.
    if (!isCurrent()) return null;
    try {
      return await loader();
    } catch (error, stackTrace) {
      if (!isCurrent()) return null;
      logger.e(
        'Could not load dashboard section: $section.',
        error: error,
        stackTrace: stackTrace,
      );
      _failedSections.add(section);
      return null;
    } finally {
      // Each batch owns one loading count per section. Release it as soon as
      // that section settles, without consuming a concurrent refresh's count.
      if (account != null &&
          _isCurrentRequest(account, generation) &&
          pendingSections.remove(section)) {
        _endLoading([section]);
        notifyListeners();
      }
    }
  }

  Future<void> retrySection({
    required DashboardSection section,
    required String account,
  }) async {
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) return;
    final request = (_retryRequests[section] ?? 0) + 1;
    _retryRequests[section] = request;
    bool isCurrent() =>
        _isCurrentRequest(account, generation) &&
        _retryRequests[section] == request;
    try {
      switch (section) {
        case DashboardSection.todaySchedule:
          await refreshTodaySchedule(account: account);
        case DashboardSection.recommendEvents:
          await refreshRecommendEvent(account: account);
        case DashboardSection.recommendPlaces:
          await refreshRecommendPlace(account: account);
        case DashboardSection.accounting:
          final accountId = _setting.accountingAccountId;
          if (accountId == null) return;
          await refreshAccounting(accountId: accountId);
        case DashboardSection.points:
          final accountId = _setting.pointAccountId;
          if (accountId == null) return;
          await refreshPoints(accountId: accountId);
      }
      if (isCurrent()) _failedSections.remove(section);
    } catch (error, stackTrace) {
      if (!isCurrent()) return;
      _failedSections.add(section);
      logger.e(
        'Could not retry dashboard section: $section.',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (isCurrent()) notifyListeners();
    }
  }

  /// Shared lifecycle for independent dashboard sections. Persistence stays in
  /// Repository; this controller publishes only the current account/request.
  Future<void> _refreshSection<T>({
    required DashboardSection section,
    required String? account,
    required int Function() advance,
    required bool Function(int) isLatest,
    required Future<T> Function() read,
    required void Function(T) apply,
  }) async {
    final generation = _accountGeneration;
    if (account == null || !_isCurrentRequest(account, generation)) return;
    final request = advance();
    bool active() =>
        _isCurrentRequest(account, generation) && isLatest(request);
    _beginLoading([section]);
    notifyListeners();
    try {
      // Listeners may synchronously switch accounts or supersede this read.
      if (!active()) return;
      final result = await read();
      if (active()) apply(result);
    } catch (_) {
      // A replaced section or account cannot report errors on the new screen.
      // Current failures still reach the View/retry action as before.
      if (active()) rethrow;
    } finally {
      if (_isCurrentRequest(account, generation)) {
        _endLoading([section]);
        notifyListeners();
      }
    }
  }

  Future<void> refreshTodaySchedule({required String account}) =>
      _refreshSection(
        section: DashboardSection.todaySchedule,
        account: account,
        advance: () => ++_todayScheduleRequest,
        isLatest: (request) => request == _todayScheduleRequest,
        read: () => repository.loadTodayEvents(account),
        apply: (events) {
          _state = _state.copyWith(todayEvents: events);
          _scheduleReady = true;
        },
      );

  Future<void> refreshRecommendEvent({required String account}) =>
      _refreshSection(
        section: DashboardSection.recommendEvents,
        account: account,
        advance: () => ++_recommendEventRequest,
        isLatest: (request) => request == _recommendEventRequest,
        read: () => repository.loadRecommendEvents(_setting.recommendEventCity),
        apply: (events) => _state = _state.copyWith(recommendEvents: events),
      );

  Future<void> refreshRecommendPlace({required String account}) =>
      _refreshSection(
        section: DashboardSection.recommendPlaces,
        account: account,
        advance: () => ++_recommendPlaceRequest,
        isLatest: (request) => request == _recommendPlaceRequest,
        read: () => repository.loadRecommendPlaces(_setting.recommendPlaceCity),
        apply: (places) => _state = _state.copyWith(recommendPlaces: places),
      );

  Future<void> refreshAccountingIfSelected(String accountId) async {
    if (_setting.accountingAccountId == accountId &&
        sharedLedger(points: false) == null) {
      await refreshAccounting(accountId: accountId);
    }
  }

  Future<void> refreshAccounting({required String accountId}) {
    if (_setting.accountingAccountId != accountId) return Future.value();
    return _refreshSection(
      section: DashboardSection.accounting,
      account: _activeAccount,
      advance: () => ++_accountingRequest,
      isLatest: (request) =>
          request == _accountingRequest &&
          _setting.accountingAccountId == accountId,
      read: () => repository.loadAccountingSummary(accountId: accountId),
      apply: (summary) {
        _failedSections.remove(DashboardSection.accounting);
        _ledgerSummaryRevisions[false] = Object();
        _state = _state.copyWith(
          accountingTotal: summary.total,
          todayAccountingTotal: summary.todayTotal,
          accountingCurrency: summary.currency,
        );
        _refreshExpandedLedgerPreview(points: false);
      },
    );
  }

  Future<void> refreshPoints({required String accountId}) {
    if (_setting.pointAccountId != accountId) return Future.value();
    return _refreshSection(
      section: DashboardSection.points,
      account: _activeAccount,
      advance: () => ++_pointsRequest,
      isLatest: (request) =>
          request == _pointsRequest && _setting.pointAccountId == accountId,
      read: () => repository.loadPointSummary(accountId: accountId),
      apply: (summary) {
        _failedSections.remove(DashboardSection.points);
        _ledgerSummaryRevisions[true] = Object();
        _state = _state.copyWith(
          pointsTotal: summary.total,
          todayPointsTotal: summary.todayTotal,
        );
        _refreshExpandedLedgerPreview(points: true);
      },
    );
  }

  final _ledgerSummaryRevisions = <bool, Object>{};

  DashboardLedgerCardState ledgerCard({required bool points}) {
    final section = _ledgerSection(points);
    final revision = _ledgerSummaryRevisions[points];
    final cached = _ledgerPreviews[points];
    final preview = cached?.scope == _ledgerPreviewScope(points)
        ? cached
        : null;
    return (
      accountId: _selectedLedgerId(points),
      currency: points ? '' : _state.accountingCurrency,
      today: revision == null
          ? null
          : (points ? _state.todayPointsTotal : _state.todayAccountingTotal),
      total: revision == null
          ? null
          : (points ? _state.pointsTotal : _state.accountingTotal),
      summaryRevision: revision,
      summary: (loading: isLoading(section), failed: hasFailed(section)),
      preview: (
        loading:
            preview?.request == _sectionRequest(section) &&
            preview?.status.loading == true,
        failed: preview?.status.failed == true,
      ),
      previewReady: preview?.ready == true,
      rows: preview?.rows ?? const [],
    );
  }

  DashboardSection _ledgerSection(bool points) =>
      points ? DashboardSection.points : DashboardSection.accounting;

  String? _selectedLedgerId(bool points) =>
      points ? _setting.pointAccountId : _setting.accountingAccountId;

  (String, String, DateTime)? _ledgerPreviewScope(bool points) {
    final id = _selectedLedgerId(points);
    if (id == null || id.isEmpty || sharedLedger(points: points) != null) {
      return null;
    }
    final now = _now();
    return (
      id,
      points ? '' : _state.accountingCurrency,
      DateTime(now.year, now.month, now.day),
    );
  }

  bool isLedgerExpanded({required bool points}) =>
      _expandedLedgers.contains(points);

  void _loadExpandedSharedPreview(bool points) {
    final id = _sharedLedgers[points]?.id;
    if (id == null || !isLedgerExpanded(points: points)) return;
    final now = _now();
    if (_sharedPreviewScopes[points] !=
        (id, DateTime(now.year, now.month, now.day))) {
      unawaited(refreshSharedSummary(points: points));
    }
  }

  void setLedgerExpanded({required bool points, required bool expanded}) {
    if (notifierDisposed) return;
    final changed = expanded
        ? _expandedLedgers.add(points)
        : _expandedLedgers.remove(points);
    if (!changed) return;
    if (expanded) {
      if (_sharedLedgers.containsKey(points)) {
        _loadExpandedSharedPreview(points);
      } else {
        _refreshExpandedLedgerPreview(points: points);
      }
    }
    notifyListeners();
  }

  void _refreshExpandedLedgerPreview({required bool points}) {
    if (!isLedgerExpanded(points: points) ||
        !_ledgerSummaryRevisions.containsKey(points)) {
      return;
    }
    unawaited(_loadLedgerPreview(points: points, retry: false));
  }

  Future<void> retryLedgerPreview({required bool points}) =>
      _loadLedgerPreview(points: points, retry: true);

  Future<void> _loadLedgerPreview({required bool points, required bool retry}) {
    final scope = _ledgerPreviewScope(points);
    if (notifierDisposed || scope == null) return Future.value();
    final request = _sectionRequest(_ledgerSection(points));
    var work = _previewLoads[points];
    if (work == null || work.$1 != scope || work.$2 != request) {
      work = (scope, request, RefreshRequestCoordinator());
      _previewLoads[points] = work;
    }
    final captured = work;
    return captured.$3.run(() async {
      if (!identical(_previewLoads[points]?.$3, captured.$3) ||
          _ledgerPreviewScope(points) != scope ||
          _sectionRequest(_ledgerSection(points)) != request) {
        return;
      }
      await _readLedgerPreview(
        points: points,
        scope: scope,
        request: request,
        retry: retry,
      );
    }, force: retry);
  }

  Future<void> _readLedgerPreview({
    required bool points,
    required (String, String, DateTime) scope,
    required int request,
    required bool retry,
  }) async {
    final account = _activeAccount;
    if (account == null) return;
    final generation = _accountGeneration;
    final section = _ledgerSection(points);
    final previous = _ledgerPreviews[points];
    final sameScope = previous?.scope == scope;
    if (sameScope &&
        previous?.request == request &&
        (!retry || previous?.status.loading == true)) {
      return;
    }
    var rows = sameScope ? previous!.rows : const <DashboardLedgerRow>[];
    final token = Object();
    final pending = (
      scope: scope,
      request: request,
      token: token,
      status: (loading: true, failed: false),
      ready: sameScope && previous?.ready == true,
      rows: rows,
    );
    _ledgerPreviews[points] = pending;
    bool isCurrent() =>
        _isCurrentRequest(account, generation) &&
        _sectionRequest(section) == request &&
        _ledgerPreviewScope(points) == scope &&
        identical(_ledgerPreviews[points]?.token, token);
    notifyListeners();
    if (!isCurrent()) return;
    var failed = false;
    try {
      if (points) {
        final records = await repository.loadPointsPreview(scope.$1);
        if (isCurrent()) {
          rows = List.unmodifiable(
            records.map(
              (row) => (
                description: row.description,
                group: row.group,
                value: row.value,
              ),
            ),
          );
        }
      } else {
        final records = await repository.loadAccountingPreview(scope.$1);
        if (isCurrent()) {
          rows = List.unmodifiable(
            records.map(
              (row) => (
                description: row.description,
                group: row.group,
                value: row.value,
              ),
            ),
          );
        }
      }
    } catch (error, stack) {
      failed = true;
      if (isCurrent()) {
        logger.w(
          'Could not read ledger preview',
          error: error,
          stackTrace: stack,
        );
      }
    } finally {
      if (isCurrent()) {
        _ledgerPreviews[points] = (
          scope: scope,
          request: request,
          token: token,
          status: (loading: false, failed: failed),
          ready: !failed || pending.ready,
          rows: rows,
        );
        notifyListeners();
      }
    }
  }

  Future<CalendarCompletionStatus> completeEvent({
    required String id,
    required String account,
    void Function()? onConfirmed,
  }) {
    if (_state.todayEvents.any((event) => event.id == id && event.isShared)) {
      return Future.error(StateError('Shared calendar events are read-only'));
    }
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) {
      return Future.value(CalendarCompletionStatus.notFound);
    }
    final key = (generation, id);
    final active = _eventCompletions[key];
    if (active != null) {
      // Join the write, but only its initiating caller may add related records.
      return active.then(
        (status) => status == CalendarCompletionStatus.completedNow
            ? CalendarCompletionStatus.alreadyCompleted
            : status,
      );
    }
    final completion = Completer<CalendarCompletionStatus>();
    final request = completion.future;
    // Register before persistence: synchronous callbacks share the same write.
    _eventCompletions[key] = request;
    void release() {
      if (identical(_eventCompletions[key], request)) {
        _eventCompletions.remove(key);
      }
    }

    unawaited(
      _completeEvent(id, account, generation, onConfirmed).then<void>(
        (status) {
          release();
          completion.complete(status);
        },
        onError: (Object error, StackTrace stack) {
          release();
          completion.completeError(error, stack);
        },
      ),
    );
    return request;
  }

  Future<CalendarCompletionStatus> _completeEvent(
    String id,
    String account,
    int generation,
    void Function()? onConfirmed,
  ) async {
    final status = await repository.completeEvent(id: id, account: account);

    if (!_isCurrentRequest(account, generation)) {
      return CalendarCompletionStatus.notFound;
    }
    _todayScheduleRequest++;
    _state = _state.copyWith(
      todayEvents: _state.todayEvents
          .where((event) => event.id != id)
          .toList(growable: false),
    );
    if (status != CalendarCompletionStatus.notFound) onConfirmed?.call();
    notifyListeners();
    return status;
  }

  void addUpcomingEvent(
    CalendarEvent event, {
    required String account,
    DateTime? currentTime,
  }) {
    if (notifierDisposed || _activeAccount != account) return;
    final events = ModelUpcomingSchedule.withEvent(
      events: _state.todayEvents,
      event: event,
      now: currentTime ?? DateTime.now(),
    );
    if (events == null) return;
    _todayScheduleRequest++;
    _state = _state.copyWith(todayEvents: events);
    notifyListeners();
  }

  /// Keeps settings writes scoped to the account and lifecycle that started
  /// them. Repository owns persistence; stale completions must not publish or
  /// launch another dashboard refresh.
  Future<bool> _saveSetting({
    required String account,
    required DashboardSetting Function(DashboardSetting current) update,
    void Function(DashboardSetting previous)? onCommitted,
  }) async {
    final generation = _accountGeneration;
    if (!_isCurrentRequest(account, generation)) return false;
    final previous = _settingsSaveTail;
    final completion = Completer<void>();
    final tail = completion.future;
    // Register before invoking persistence, whose callbacks may re-enter.
    _settingsSaveTail = tail;
    try {
      if (previous != null) await previous;
      if (!_isCurrentRequest(account, generation)) return false;
      final setting = update(_setting);
      _settingsRequest++;
      await repository.saveDashboardSetting(account: account, setting: setting);
      if (!_isCurrentRequest(account, generation)) return false;
      // Reads started before this write completed cannot restore old settings.
      _settingsRequest++;
      final previousSetting = _setting;
      _setting = setting;
      onCommitted?.call(previousSetting);
      notifyListeners();
      return _isCurrentRequest(account, generation);
    } catch (_) {
      if (!_isCurrentRequest(account, generation)) return false;
      rethrow;
    } finally {
      // Release queued changes even on failure; each caller receives its own
      // error, and the next change rebases on the last confirmed setting.
      if (identical(_settingsSaveTail, tail)) _settingsSaveTail = null;
      completion.complete();
    }
  }

  Future<void> changeEventCity({
    required String account,
    required String city,
  }) async {
    if (!await _saveSetting(
      account: account,
      update: (current) => current.copyWith(recommendEventCity: city),
    )) {
      return;
    }

    await refreshRecommendEvent(account: account);
  }

  Future<void> changePlaceCity({
    required String account,
    required String city,
  }) async {
    if (!await _saveSetting(
      account: account,
      update: (current) => current.copyWith(recommendPlaceCity: city),
    )) {
      return;
    }

    await refreshRecommendPlace(account: account);
  }

  Future<void> changeAccountingAccount({
    required String account,
    required String? accountId,
    required String? accountName,
  }) async {
    if (!await _saveSetting(
      account: account,
      update: (current) => current.copyWith(
        accountingAccountId: accountId,
        accountingAccountName: accountName,
      ),
      onCommitted: (previous) {
        if (previous.accountingAccountId != accountId) {
          _clearLedgerSummary(points: false, hasAccount: accountId != null);
        }
      },
    )) {
      return;
    }
    if (accountId != null && _setting.accountingAccountId == accountId) {
      await retrySection(
        section: DashboardSection.accounting,
        account: account,
      );
    }
  }

  Future<void> changePointAccount({
    required String account,
    required String? accountId,
    required String? accountName,
  }) async {
    if (!await _saveSetting(
      account: account,
      update: (current) => current.copyWith(
        pointAccountId: accountId,
        pointAccountName: accountName,
      ),
      onCommitted: (previous) {
        if (previous.pointAccountId != accountId) {
          _clearLedgerSummary(points: true, hasAccount: accountId != null);
        }
      },
    )) {
      return;
    }
    if (accountId != null && _setting.pointAccountId == accountId) {
      await retrySection(section: DashboardSection.points, account: account);
    }
  }

  void _clearLedgerSummary({
    required bool points,
    required bool hasAccount,
    bool invalidateRequest = true,
  }) {
    _ledgerPreviews.remove(points);
    _previewLoads.remove(points);
    final section = _ledgerSection(points);
    _retryRequests[section] = (_retryRequests[section] ?? 0) + 1;
    _failedSections.remove(section);
    if (hasAccount) {
      _ledgerSummaryRevisions.remove(points);
    } else {
      _ledgerSummaryRevisions[points] = Object();
    }
    if (points) {
      if (invalidateRequest) _pointsRequest++;
      _state = _state.copyWith(pointsTotal: 0, todayPointsTotal: 0);
    } else {
      if (invalidateRequest) _accountingRequest++;
      _state = _state.copyWith(
        accountingTotal: 0,
        todayAccountingTotal: 0,
        accountingCurrency: '',
      );
    }
  }
}
