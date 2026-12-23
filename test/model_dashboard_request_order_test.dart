import 'dart:async';

import 'support/dashboard_recommendation_test_mixin.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_city.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/recommended_event.dart';
import 'package:life_pilot/pages/home/model/place/recommended_place.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/utils/provider_locale.dart';

void main() {
  test(
    'recommendations wait for settings but not slow core summaries',
    () async {
      final repository = _SettingsGateRepository();
      final model = _model(repository)..switchAccount('user');
      final core = model.refreshCore(account: 'user');
      var ready = false;
      final settings = model
          .waitForSettings(account: 'user')
          .then((_) => ready = true);
      await Future<void>.delayed(Duration.zero);
      expect(ready, false);
      repository.settings.single.complete(
        _setting().copyWith(recommendEventCity: '台中'),
      );
      await settings;
      expect(model.isLoading(DashboardSection.accounting), isTrue);
      await model.refreshRecommendEvent(account: 'user');
      expect(repository.eventCity, '台中');
      expect(repository.settings.length, 1);
      repository.finishSummaries();
      await core;
      model.dispose();
    },
  );

  test(
    'settings wait follows newer refresh instead of using older settings',
    () async {
      final repository = _SettingsGateRepository();
      final model = _model(repository)..switchAccount('user');
      final first = model.refreshCore(account: 'user');
      var ready = false;
      final settings = model
          .waitForSettings(account: 'user')
          .then((_) => ready = true);
      final second = model.refreshCore(account: 'user');
      repository.settings[0].complete(
        _setting().copyWith(recommendEventCity: '舊城市'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(ready, false);
      repository.settings[1].complete(
        _setting().copyWith(recommendEventCity: '新城市'),
      );
      await settings;
      expect(model.setting.recommendEventCity, '新城市');
      repository.finishSummaries();
      await Future.wait([first, second]);
      model.dispose();
    },
  );

  test(
    'late settings from an old account cannot overwrite the new account',
    () async {
      final repository = _SettingsGateRepository();
      final model = _model(repository)..switchAccount('old');
      final first = model.refreshCore(account: 'old');
      model.switchAccount('new');
      final second = model.refreshCore(account: 'new');
      repository.settings[1].complete(
        _setting().copyWith(recommendEventCity: '新城市'),
      );
      await model.waitForSettings(account: 'new');
      repository.settings[0].complete(
        _setting().copyWith(recommendEventCity: '舊城市'),
      );
      await first;
      expect(model.setting.recommendEventCity, '新城市');
      repository.finishSummaries();
      await second;
      model.dispose();
    },
  );
  test(
    'latest recommendation request wins when an older request finishes last',
    () async {
      final repository = _RecommendationOrderRepository();
      final model = _model(repository)..switchAccount('user');

      final firstRequest = model.refreshRecommendEvent(account: 'user');
      final secondRequest = model.refreshRecommendEvent(account: 'user');

      repository.secondEvents.complete([_event('new')]);
      await secondRequest;
      repository.firstEvents.complete([_event('old')]);
      await firstRequest;

      expect(model.state.recommendEvents.single.name, 'new');
    },
  );

  test(
    'late core refresh cannot overwrite a newer accounting selection',
    () async {
      final repository = _RefreshOrderRepository();
      final model = _model(repository);
      model.switchAccount('user');

      final fullRefresh = model.refreshCore(account: 'user');
      await Future<void>.delayed(Duration.zero);
      final latestSelection = model.refreshAccounting(accountId: 'old-account');
      await latestSelection;

      repository.oldAccounting.complete(
        const AccountingDashboardSummary(total: 99, currency: 'USD'),
      );
      await fullRefresh;

      expect(model.state.accountingTotal, 1);
      expect(model.state.accountingCurrency, 'TWD');
    },
  );

  test('request from the previous user cannot update the dashboard', () async {
    final repository = _AccountSwitchRepository();
    final model = _model(repository)..switchAccount('first-user');

    final oldRequest = model.refreshRecommendEvent(account: 'first-user');
    await Future<void>.delayed(Duration.zero);
    model.switchAccount('second-user');

    repository.oldEvents.complete([_event('old-user-event')]);
    await oldRequest;

    expect(model.state.recommendEvents, isEmpty);
    expect(model.isLoading(DashboardSection.recommendEvents), isFalse);
  });

  test(
    'clearing dashboard accounts removes saved selections and records',
    () async {
      final repository = _ClearSelectionRepository();
      final model = _model(repository)..switchAccount('user');

      await model.changeAccountingAccount(
        account: 'user',
        accountId: 'account',
        accountName: 'Accounting',
      );
      await model.changePointAccount(
        account: 'user',
        accountId: 'points',
        accountName: 'Points',
      );
      await model.retryLedgerPreview(points: false);
      await model.retryLedgerPreview(points: true);
      expect(model.ledgerCard(points: false).rows, isNotEmpty);
      expect(model.ledgerCard(points: true).rows, isNotEmpty);

      await model.changeAccountingAccount(
        account: 'user',
        accountId: null,
        accountName: null,
      );
      await model.changePointAccount(
        account: 'user',
        accountId: null,
        accountName: null,
      );

      expect(model.setting.accountingAccountId, isNull);
      expect(model.setting.accountingAccountName, isNull);
      expect(model.setting.pointAccountId, isNull);
      expect(model.setting.pointAccountName, isNull);
      expect(model.ledgerCard(points: false).rows, isEmpty);
      expect(model.ledgerCard(points: true).rows, isEmpty);
      expect(repository.savedSetting?.accountingAccountId, isNull);
      expect(repository.savedSetting?.pointAccountId, isNull);
    },
  );

  test(
    'selecting dashboard accounts loads totals and defers previews until expanded',
    () async {
      final repository = _ClearSelectionRepository();
      final model = _model(repository)..switchAccount('user');

      await model.changeAccountingAccount(
        account: 'user',
        accountId: 'account',
        accountName: 'Accounting',
      );
      await model.changePointAccount(
        account: 'user',
        accountId: 'points',
        accountName: 'Points',
      );

      expect(model.ledgerCard(points: false).total, 1);
      expect(model.ledgerCard(points: true).total, 1);
      expect(model.ledgerCard(points: false).rows, isEmpty);
      expect(model.ledgerCard(points: true).rows, isEmpty);
      model.setLedgerExpanded(points: false, expanded: true);
      model.setLedgerExpanded(points: true, expanded: true);
      await Future<void>.delayed(Duration.zero);
      expect(model.ledgerCard(points: false).rows.single.description, 'record');
      expect(model.ledgerCard(points: true).rows.single.description, 'record');
      expect(repository.savedSetting?.accountingAccountId, 'account');
      expect(repository.savedSetting?.pointAccountId, 'points');
    },
  );

  test(
    'section refreshes reuse loaded settings without another settings query',
    () async {
      final repository = _SectionRefreshRepository();
      final model = _model(repository)..switchAccount('user');

      await model.refreshTodaySchedule(account: 'user');
      await model.refreshRecommendEvent(account: 'user');
      await model.refreshRecommendPlace(account: 'user');

      expect(repository.settingLoadCount, 0);
      expect(repository.eventCity, model.setting.recommendEventCity);
      expect(repository.placeCity, model.setting.recommendPlaceCity);
    },
  );

  test(
    'core refresh reuses dashboard bootstrap before reading today schedule',
    () async {
      final repository = _ParallelInitialLoadRepository();
      final model = _model(repository)..switchAccount('user');

      final refresh = model.refreshCore(account: 'user');
      await Future<void>.delayed(Duration.zero);

      expect(repository.todayEventsStarted, isFalse);

      repository.setting.complete(_setting());
      await refresh;
      expect(repository.todayEventsStarted, isTrue);
    },
  );

  test('requested recommendation sections publish independently', () async {
    final repository = _ProgressiveFullRepository();
    final model = _model(repository)..switchAccount('user');

    final refresh = Future.wait([
      model.refreshCore(account: 'user'),
      model.refreshRecommendEvent(account: 'user'),
      model.refreshRecommendPlace(account: 'user'),
    ]);
    await Future<void>.delayed(Duration.zero);
    repository.accounting.complete(const AccountingDashboardSummary.empty());
    repository.recommendEvents.complete([_event('Event first')]);
    await Future<void>.delayed(Duration.zero);

    expect(model.state.recommendEvents.single.name, 'Event first');
    expect(model.state.recommendPlaces, isEmpty);
    expect(model.ledgerCard(points: false).rows, isEmpty);
    expect(model.ledgerCard(points: true).rows, isEmpty);

    repository.recommendPlaces.complete([]);
    await Future<void>.delayed(Duration.zero);
    expect(model.state.recommendEvents.single.name, 'Event first');
    expect(model.state.recommendPlaces, isEmpty);
    repository.points.complete(const PointDashboardSummary.empty());
    await refresh;
  });

  test('core refresh does not load deferred recommendation sections', () async {
    final repository = _CoreFirstRepository();
    final model = _model(repository)..switchAccount('user');

    await model.refreshCore(account: 'user');

    expect(repository.todayCalls, 1);
    expect(repository.accountingCalls, 1);
    expect(repository.pointCalls, 1);
    expect(repository.recommendEventCalls, 0);
    expect(repository.recommendPlaceCalls, 0);
  });

  test('core refresh publishes today schedule before slow summaries', () async {
    final repository = _ProgressiveCoreRepository();
    final model = _model(repository)..switchAccount('user');

    final refresh = model.refreshCore(account: 'user');
    await Future<void>.delayed(Duration.zero);
    repository.todayEvents.complete([
      CalendarEvent(id: 'today', name: 'Today first'),
    ]);
    await Future<void>.delayed(Duration.zero);

    expect(model.state.todayEvents.single.name, 'Today first');
    expect(model.ledgerCard(points: false).rows, isEmpty);
    expect(model.ledgerCard(points: true).rows, isEmpty);

    repository.accounting.complete(const AccountingDashboardSummary.empty());
    repository.points.complete(const PointDashboardSummary.empty());
    await refresh;
  });

  test('city lists are cached until a forced refresh', () async {
    final repository = _CityCacheRepository();
    final model = _model(repository)..switchAccount('user');

    await model.loadRecommendationCities('user');
    await model.loadRecommendationCities('user');

    expect(repository.calls, 1);

    await model.loadRecommendationCities('user', forceRefresh: true);

    expect(repository.calls, 2);
  });

  test('city requests in progress are shared by concurrent callers', () async {
    final repository = _PendingCityRepository();
    final model = _model(repository)..switchAccount('user');

    final first = model.loadRecommendationCities('user');
    final second = model.loadRecommendationCities('user');
    await Future<void>.delayed(Duration.zero);

    expect(repository.calls, 1);
    repository.result.complete((
      events: const <DashboardCity>[],
      places: const <DashboardCity>[],
    ));
    await Future.wait([first, second]);
  });

  test('switching account does not reuse the previous city request', () async {
    final repository = _AccountCityRepository();
    final model = _model(repository)..switchAccount('first-user');

    final oldRequest = model.loadRecommendationCities('first-user');
    await Future<void>.delayed(Duration.zero);
    model.switchAccount('second-user');
    final newRequest = model.loadRecommendationCities('second-user');

    repository.first.complete((
      events: const <DashboardCity>[],
      places: const <DashboardCity>[],
    ));
    repository.second.complete((
      events: const <DashboardCity>[],
      places: const <DashboardCity>[],
    ));
    await Future.wait([oldRequest, newRequest]);

    expect(repository.calls, 2);
  });

  test(
    'completing an event removes it without querying the calendar again',
    () async {
      final repository = _CompleteEventRepository();
      final model = _model(repository)..switchAccount('user');

      await model.refreshTodaySchedule(account: 'user');
      expect(model.state.todayEvents.single.id, 'event');

      await model.completeEvent(id: 'event', account: 'user');

      expect(repository.eventLoads, 1);
      expect(repository.completedIds, ['event']);
      expect(model.state.todayEvents, isEmpty);
    },
  );

  test(
    'new calendar item updates only the active account and visible range',
    () {
      final model = _model(_CityCacheRepository())..switchAccount('user');
      final now = DateTime(2026, 9, 14, 12);

      model.addUpcomingEvent(
        CalendarEvent(
          id: 'visible',
          name: 'Visible event',
          startDate: DateTime(2026, 9, 15),
        ),
        account: 'user',
        currentTime: now,
      );
      model.addUpcomingEvent(
        CalendarEvent(
          id: 'later',
          name: 'Later event',
          startDate: DateTime(2026, 9, 20),
        ),
        account: 'user',
        currentTime: now,
      );
      model.addUpcomingEvent(
        CalendarEvent(
          id: 'other-user',
          name: 'Other user event',
          startDate: DateTime(2026, 9, 15),
        ),
        account: 'other-user',
        currentTime: now,
      );

      expect(model.state.todayEvents.map((event) => event.id), ['visible']);
    },
  );
}

ControllerDashboard _model(DashboardRepository repository) =>
    ControllerDashboard(
      repository: repository,
      localeProvider: ProviderLocale(locale: const Locale('zh')),
    );

RecommendedEvent _event(String name) => RecommendedEvent(id: name, name: name);

IncomeExpenseItem _income(String description) =>
    IncomeExpenseItem(description: description, value: 1, currency: 'TWD');

DashboardSetting _setting() => DashboardSetting(
  recommendEventCity: '台北',
  recommendPlaceCity: '台北',
  language: 'zh',
  accountingAccountId: 'old-account',
  pointAccountId: 'point-account',
);

class _RecommendationOrderRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final firstEvents = Completer<List<RecommendedEvent>>();
  final secondEvents = Completer<List<RecommendedEvent>>();
  int _eventCalls = 0;

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) {
    _eventCalls++;
    return _eventCalls == 1 ? firstEvents.future : secondEvents.future;
  }
}

class _RefreshOrderRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final oldAccounting = Completer<AccountingDashboardSummary>();
  int _accountingCalls = 0;

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async => [];

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async => [];

  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) async => [];

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) {
    _accountingCalls++;
    return _accountingCalls == 1
        ? oldAccounting.future
        : Future.value(
            const AccountingDashboardSummary(total: 1, currency: 'TWD'),
          );
  }

  @override
  Future<PointDashboardSummary> loadPointSummary({
    required String accountId,
  }) async => const PointDashboardSummary.empty();
}

class _AccountSwitchRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final oldEvents = Completer<List<RecommendedEvent>>();

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) =>
      oldEvents.future;
}

class _SectionRefreshRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  int settingLoadCount = 0;
  String? eventCity;
  String? placeCity;

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async {
    settingLoadCount++;
    return _setting();
  }

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async => [];

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async {
    eventCity = city;
    return [];
  }

  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) async {
    placeCity = city;
    return [];
  }
}

class _ParallelInitialLoadRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final setting = Completer<DashboardSetting>();
  bool todayEventsStarted = false;

  @override
  Future<DashboardSetting> loadDashboardSetting({required String account}) =>
      setting.future;

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async {
    todayEventsStarted = true;
    return [];
  }

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async => [];

  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) async => [];

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) async => const AccountingDashboardSummary.empty();

  @override
  Future<PointDashboardSummary> loadPointSummary({
    required String accountId,
  }) async => const PointDashboardSummary.empty();
}

class _ProgressiveFullRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final recommendEvents = Completer<List<RecommendedEvent>>();
  final recommendPlaces = Completer<List<RecommendedPlace>>();
  final accounting = Completer<AccountingDashboardSummary>();
  final points = Completer<PointDashboardSummary>();

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async => [];

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) =>
      recommendEvents.future;

  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) =>
      recommendPlaces.future;

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) => accounting.future;

  @override
  Future<PointDashboardSummary> loadPointSummary({required String accountId}) =>
      points.future;
}

class _CoreFirstRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  int todayCalls = 0;
  int accountingCalls = 0;
  int pointCalls = 0;
  int recommendEventCalls = 0;
  int recommendPlaceCalls = 0;

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async {
    todayCalls++;
    return [];
  }

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) async {
    accountingCalls++;
    return const AccountingDashboardSummary.empty();
  }

  @override
  Future<PointDashboardSummary> loadPointSummary({
    required String accountId,
  }) async {
    pointCalls++;
    return const PointDashboardSummary.empty();
  }

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async {
    recommendEventCalls++;
    return [];
  }

  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) async {
    recommendPlaceCalls++;
    return [];
  }
}

class _ProgressiveCoreRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final todayEvents = Completer<List<CalendarEvent>>();
  final accounting = Completer<AccountingDashboardSummary>();
  final points = Completer<PointDashboardSummary>();

  @override
  Future<DashboardSetting> loadDashboardSetting({
    required String account,
  }) async => _setting();

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) =>
      todayEvents.future;

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) => accounting.future;

  @override
  Future<PointDashboardSummary> loadPointSummary({required String accountId}) =>
      points.future;
}

class _SettingsGateRepository extends _ProgressiveCoreRepository {
  final settings = <Completer<DashboardSetting>>[];
  String? eventCity;
  @override
  Future<DashboardSetting> loadDashboardSetting({required String account}) {
    final pending = Completer<DashboardSetting>();
    settings.add(pending);
    return pending.future;
  }

  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) async {
    eventCity = city;
    return [];
  }

  void finishSummaries() {
    todayEvents.complete([]);
    accounting.complete(const AccountingDashboardSummary.empty());
    points.complete(const PointDashboardSummary.empty());
  }
}

class _ClearSelectionRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  DashboardSetting? savedSetting;

  @override
  Future<void> saveDashboardSetting({
    required String account,
    required DashboardSetting setting,
  }) async {
    savedSetting = setting;
  }

  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) async => const AccountingDashboardSummary(total: 1, currency: 'TWD');

  @override
  Future<PointDashboardSummary> loadPointSummary({
    required String accountId,
  }) async => const PointDashboardSummary(total: 1);

  @override
  Future<List<IncomeExpenseItem>> loadAccountingPreview(
    String accountId,
  ) async => [_income('record')];

  @override
  Future<List<PointRecordItem>> loadPointsPreview(String accountId) async => [
    PointRecordItem(description: 'record', type: 'point', value: 1),
  ];
}

class _CityCacheRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  int calls = 0;

  @override
  Future<({List<DashboardCity> events, List<DashboardCity> places})>
  loadRecommendationCityCounts() async {
    calls++;
    return (events: const <DashboardCity>[], places: const <DashboardCity>[]);
  }
}

class _PendingCityRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final result =
      Completer<({List<DashboardCity> events, List<DashboardCity> places})>();
  int calls = 0;

  @override
  Future<({List<DashboardCity> events, List<DashboardCity> places})>
  loadRecommendationCityCounts() {
    calls++;
    return result.future;
  }
}

class _AccountCityRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  final first =
      Completer<({List<DashboardCity> events, List<DashboardCity> places})>();
  final second =
      Completer<({List<DashboardCity> events, List<DashboardCity> places})>();
  int calls = 0;

  @override
  Future<({List<DashboardCity> events, List<DashboardCity> places})>
  loadRecommendationCityCounts() {
    calls++;
    return calls == 1 ? first.future : second.future;
  }
}

class _CompleteEventRepository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  int eventLoads = 0;
  final List<String> completedIds = [];

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) async {
    eventLoads++;
    return [CalendarEvent(id: 'event', name: 'Event')];
  }

  @override
  Future<CalendarCompletionStatus> completeEvent({
    required String id,
    required String account,
  }) async {
    completedIds.add(id);
    return CalendarCompletionStatus.completedNow;
  }
}
