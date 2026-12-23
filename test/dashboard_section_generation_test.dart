import 'dart:async';
import 'support/dashboard_recommendation_test_mixin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/model/event/recommended_event.dart';
import 'package:life_pilot/pages/home/model/place/recommended_place.dart';
import 'package:life_pilot/pages/home/repository/repository_dashboard.dart';
import 'package:life_pilot/utils/provider_locale.dart';

DashboardSetting _setting() => DashboardSetting(
  recommendEventCity: '',
  recommendPlaceCity: '',
  language: 'en',
  accountingAccountId: 'cash',
  pointAccountId: 'points',
);

class _Repository extends DashboardRepository
    with DashboardRecommendationTestMixin {
  int settingsReads = 0;
  void Function()? onSettingsRead;
  DashboardSection? target;
  bool gateSettings = false;
  String currency = 'TWD';
  final settings = <Completer<DashboardSetting>>[];
  final pending = <({void Function() succeed, void Function() fail})>[];
  final calls = <DashboardSection, int>{};
  final previews = <Completer<List<IncomeExpenseItem>>>[];

  Future<T> load<T>(DashboardSection section, T result) {
    calls.update(section, (value) => value + 1, ifAbsent: () => 1);
    if (section != target) return Future.value(result);
    final completer = Completer<T>();
    pending.add((
      succeed: () => completer.complete(result),
      fail: () => completer.completeError(StateError('source unavailable')),
    ));
    return completer.future;
  }

  @override
  Future<DashboardSetting> loadDashboardSetting({required String account}) {
    settingsReads++;
    if (!gateSettings) return Future.value(_setting());
    final completer = Completer<DashboardSetting>();
    settings.add(completer);
    onSettingsRead?.call();
    return completer.future;
  }

  @override
  Future<void> saveDashboardSetting({
    required String account,
    required DashboardSetting setting,
  }) async {}

  @override
  Future<List<CalendarEvent>> loadTodayEvents(String account) =>
      load(DashboardSection.todaySchedule, <CalendarEvent>[]);
  @override
  Future<List<RecommendedEvent>> loadRecommendEvents(String city) =>
      load(DashboardSection.recommendEvents, <RecommendedEvent>[]);
  @override
  Future<List<RecommendedPlace>> loadRecommendPlaces(String city) =>
      load(DashboardSection.recommendPlaces, <RecommendedPlace>[]);
  @override
  Future<AccountingDashboardSummary> loadAccountingSummary({
    required String accountId,
  }) => load(
    DashboardSection.accounting,
    AccountingDashboardSummary(total: 20, todayTotal: 4, currency: currency),
  );
  @override
  Future<PointDashboardSummary> loadPointSummary({required String accountId}) =>
      load(DashboardSection.points, const PointDashboardSummary.empty());

  @override
  Future<List<IncomeExpenseItem>> loadAccountingPreview(String accountId) {
    expect(accountId, 'cash');
    final pending = Completer<List<IncomeExpenseItem>>();
    previews.add(pending);
    return pending.future;
  }
}

void main() {
  late _Repository repository;
  late ControllerDashboard controller;
  late ProviderLocale locale;
  late DateTime now;
  setUp(() {
    repository = _Repository();
    now = DateTime(2026, 12, 19, 16);
    locale = ProviderLocale(locale: const Locale('en'));
    controller = ControllerDashboard(
      repository: repository,
      localeProvider: locale,
      now: () => now,
    )..switchAccount('user');
  });
  tearDown(() {
    controller.dispose();
    locale.dispose();
  });

  test(
    'day change refreshes only the schedule and authorized ledgers',
    () async {
      await controller.refreshCore(account: 'user');
      repository.calls.clear();
      final settingsReads = repository.settingsReads;
      await controller.refreshForDayChange(
        account: 'user',
        includePoints: true,
      );
      expect(repository.calls, {
        DashboardSection.todaySchedule: 1,
        DashboardSection.accounting: 1,
        DashboardSection.points: 1,
      });
      repository.calls.clear();
      await controller.refreshForDayChange(
        account: 'user',
        includePoints: false,
      );
      expect(repository.calls, {
        DashboardSection.todaySchedule: 1,
        DashboardSection.accounting: 1,
      });
      expect(repository.settingsReads, settingsReads);
    },
  );

  test(
    'collapsed ledgers defer preview until opened and cache reopens',
    () async {
      await controller.refreshCore(account: 'user');
      expect(repository.previews, isEmpty);
      controller.setLedgerExpanded(points: false, expanded: true);
      expect(repository.previews, hasLength(1));
      expect(controller.ledgerCard(points: false).preview.loading, isTrue);
      controller.setLedgerExpanded(points: false, expanded: false);
      controller.setLedgerExpanded(points: false, expanded: true);
      expect(repository.previews, hasLength(1));
      repository.previews.single.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(controller.ledgerCard(points: false).preview.loading, isFalse);
      controller.setLedgerExpanded(points: false, expanded: false);
      controller.setLedgerExpanded(points: false, expanded: true);
      expect(repository.previews, hasLength(1));
    },
  );

  test(
    'manual preview refresh queues one read behind the active read',
    () async {
      await controller.refreshCore(account: 'user');
      controller.setLedgerExpanded(points: false, expanded: true);
      final firstRetry = controller.retryLedgerPreview(points: false);
      final secondRetry = controller.retryLedgerPreview(points: false);
      expect(repository.previews, hasLength(1));
      repository.previews.first.complete([]);
      await Future<void>.delayed(Duration.zero);
      expect(repository.previews, hasLength(2));
      repository.previews.last.complete([
        IncomeExpenseItem.fromJson({'description': 'fresh', 'value': 3}),
      ]);
      await Future.wait([firstRetry, secondRetry]);
      expect(
        controller.ledgerCard(points: false).rows.single.description,
        'fresh',
      );
    },
  );

  test(
    'a settings refresh cannot publish totals from the old ledger',
    () async {
      await controller.refreshCore(account: 'user');
      repository.gateSettings = true;
      repository.target = DashboardSection.accounting;
      final core = controller.refreshCore(account: 'user');
      final old = controller.refreshAccounting(accountId: 'cash');
      expect(repository.pending, hasLength(1));
      repository.currency = 'USD';
      repository.settings.single.complete(
        _setting().copyWith(accountingAccountId: 'replacement'),
      );
      await Future<void>.delayed(Duration.zero);
      expect(repository.pending, hasLength(2));
      expect(controller.ledgerCard(points: false).accountId, 'replacement');
      expect(controller.ledgerCard(points: false).total, isNull);
      repository.pending.last.succeed();
      await core;
      repository.pending.first.succeed();
      await old;
      expect(controller.ledgerCard(points: false).currency, 'USD');
    },
  );

  test(
    'keeps same-scope preview on refresh, but not across currency or day',
    () async {
      Future<void> settle() => Future<void>.delayed(Duration.zero);
      DashboardLedgerCardState card() => controller.ledgerCard(points: false);
      List<IncomeExpenseItem> preview(String name) => [
        IncomeExpenseItem.fromJson({
          'description': name,
          'value': 4,
          'currency': 'TWD',
        }),
      ];

      await controller.refreshCore(account: 'user');
      controller.setLedgerExpanded(points: false, expanded: true);
      repository.previews.single.complete(preview('first'));
      await settle();
      await controller.changeAccountingAccount(
        account: 'user',
        accountId: 'cash',
        accountName: 'Renamed cash account',
      );
      expect(card().rows.single.description, 'first');
      expect(card().preview.loading, isTrue);
      repository.previews.last.completeError(StateError('read failed'));
      await settle();
      expect(card().rows.single.description, 'first');
      expect(card().total, 20);
      expect(card().preview.failed, isTrue);

      final oldCurrency = controller.retryLedgerPreview(points: false);
      final stale = repository.previews.last;
      repository.currency = 'USD';
      await controller.refreshAccounting(accountId: 'cash');
      expect(card().rows, isEmpty);
      stale.complete(preview('old currency'));
      await oldCurrency;
      expect(card().rows, isEmpty);
      repository.previews.last.complete(preview('new currency'));
      await settle();
      expect(card().rows.single.description, 'new currency');

      now = DateTime(2026, 12, 20);
      expect(card().rows, isEmpty);
      await controller.refreshForDayChange(
        account: 'user',
        includePoints: false,
      );
      expect(card().preview.loading, isTrue);
      repository.previews.last.complete(preview('new day'));
      await settle();
      expect(card().rows.single.description, 'new day');
    },
  );

  test(
    'preview retry keeps totals and ignores a late old-account result',
    () async {
      await controller.refreshCore(account: 'user');
      final before = Map.of(repository.calls);
      final totals = controller.state.accountingTotal;
      final summaryRevision = controller
          .ledgerCard(points: false)
          .summaryRevision;
      final first = controller.retryLedgerPreview(points: false);
      expect(controller.ledgerCard(points: false).preview.loading, isTrue);
      repository.previews.single.completeError(
        StateError('preview unavailable'),
      );
      await first;
      expect(controller.state.accountingTotal, totals);
      final card = controller.ledgerCard(points: false);
      expect(card.summary.failed, isFalse);
      expect(card.preview.failed, isTrue);
      expect(card.summaryRevision, same(summaryRevision));
      final second = controller.retryLedgerPreview(points: false);
      expect(repository.calls, before);
      controller.switchAccount('other');
      repository.previews.last.complete([
        IncomeExpenseItem.fromJson({
          'id': 'old',
          'description': 'old',
          'value': 1,
        }),
      ]);
      await second;
      expect(controller.ledgerCard(points: false).rows, isEmpty);
      expect(controller.ledgerCard(points: false).preview.failed, isFalse);
      expect(controller.ledgerCard(points: false).today, isNull);
    },
  );

  {
    test(
      'account change during core refresh prevents all obsolete reads',
      () async {
        var changed = false;
        controller.addListener(() {
          if (!changed &&
              controller.isLoading(DashboardSection.todaySchedule)) {
            changed = true;
            controller.switchAccount('other');
          }
        });
        await controller.refreshCore(account: 'user');
        expect(repository.calls, isEmpty);
        expect(repository.settingsReads, 0);
        expect(DashboardSection.values.where(controller.isLoading), isEmpty);
      },
    );
  }
  for (final changeAccount in [true, false]) {
    test(
      'settings waiter follows synchronous newer refresh (new account: $changeAccount)',
      () async {
        repository.gateSettings = true;
        Future<void>? newer;
        var started = false;
        final nextAccount = changeAccount ? 'other' : 'user';
        repository.onSettingsRead = () {
          if (started) return;
          started = true;
          if (changeAccount) controller.switchAccount(nextAccount);
          newer = controller.refreshCore(account: nextAccount);
        };
        final first = controller.refreshCore(account: 'user');
        expect(repository.settings.length, 2);
        var settingsReady = false;
        final waiting = controller
            .waitForSettings(account: nextAccount)
            .then((_) => settingsReady = true);
        repository.settings.first.complete(
          _setting().copyWith(recommendEventCity: 'old'),
        );
        await first;
        expect(settingsReady, isFalse);
        repository.settings.last.complete(
          _setting().copyWith(recommendEventCity: 'new'),
        );
        await newer;
        await waiting;
        expect(controller.setting.recommendEventCity, 'new');
        expect(settingsReady, isTrue);
        expect(DashboardSection.values.where(controller.isLoading), isEmpty);
      },
    );
  }

  for (final section in DashboardSection.values) {
    Future<void> refreshSection() => switch (section) {
      DashboardSection.todaySchedule => controller.refreshTodaySchedule(
        account: 'user',
      ),
      DashboardSection.recommendEvents => controller.refreshRecommendEvent(
        account: 'user',
      ),
      DashboardSection.recommendPlaces => controller.refreshRecommendPlace(
        account: 'user',
      ),
      DashboardSection.accounting => controller.refreshAccounting(
        accountId: 'cash',
      ),
      DashboardSection.points => controller.refreshPoints(accountId: 'points'),
    };

    for (final change in ['superseded', 'account', 'none']) {
      test(
        '$section single refresh failure after $change respects scope',
        () async {
          await controller.refreshCore(account: 'user');
          repository.target = section;
          final old = refreshSection();
          final checked = expectLater(
            old,
            change == 'none' ? throwsStateError : completes,
          );
          Future<void>? fresh;
          if (change == 'superseded') {
            fresh = refreshSection();
            repository.pending.last.succeed();
            await fresh;
            // The old operation still owns one loading count until it finishes.
            expect(controller.isLoading(section), isTrue);
          } else if (change == 'account') {
            controller.switchAccount('other');
          }
          repository.pending.first.fail();
          await checked;
          expect(controller.isLoading(section), isFalse);
          expect(controller.hasFailed(section), isFalse);
          if (change == 'none') {
            final retry = refreshSection();
            repository.pending.last.succeed();
            await retry;
            expect(controller.isLoading(section), isFalse);
          }
        },
      );
    }

    test(
      '$section skips unsent read after account switch during publication',
      () async {
        var switched = false;
        controller.addListener(() {
          if (!switched && controller.isLoading(section)) {
            switched = true;
            controller.switchAccount('another');
          }
        });
        await refreshSection();
        expect(repository.calls[section] ?? 0, 0);
        expect(controller.isLoading(section), isFalse);
      },
    );

    test(
      '$section skips superseded read started by a synchronous listener',
      () async {
        await controller.waitForSettings(account: 'user');
        Future<void>? newer;
        var started = false;
        controller.addListener(() {
          if (!started && controller.isLoading(section)) {
            started = true;
            newer = refreshSection();
          }
        });
        final first = refreshSection();
        await first;
        await newer;
        expect(repository.calls[section], 1);
        expect(controller.isLoading(section), isFalse);
      },
    );

    test(
      'independent reads release completed sections while $section remains pending',
      () async {
        await controller.waitForSettings(account: 'user');
        repository.target = section;
        final pending = refreshSection();
        await Future<void>.delayed(Duration.zero);
        for (final other in DashboardSection.values) {
          expect(
            controller.isLoading(other),
            other == section,
            reason: '$other',
          );
        }
        repository.pending.single.succeed();
        await pending;
        expect(controller.isLoading(section), isFalse);
      },
    );
    test(
      'late $section failure cannot mark a newer successful refresh failed',
      () async {
        repository.target = section;
        await controller.waitForSettings(account: 'user');
        final first = controller.retrySection(
          section: section,
          account: 'user',
        );
        await Future<void>.delayed(Duration.zero);
        final second = controller.retrySection(
          section: section,
          account: 'user',
        );
        await Future<void>.delayed(Duration.zero);
        expect(repository.pending.length, 2);
        repository.pending.last.succeed();
        await second;
        repository.pending.first.fail();
        await first;
        expect(controller.hasFailed(section), false);
        expect(controller.isLoading(section), isFalse);
      },
    );
  }

  for (final section in [
    DashboardSection.todaySchedule,
    DashboardSection.accounting,
    DashboardSection.points,
  ]) {
    test(
      'refreshCore releases other summaries while $section is pending',
      () async {
        repository.target = section;
        final pending = controller.refreshCore(account: 'user');
        await Future<void>.delayed(Duration.zero);
        for (final other in [
          DashboardSection.todaySchedule,
          DashboardSection.accounting,
          DashboardSection.points,
        ]) {
          expect(controller.isLoading(other), other == section);
        }
        repository.pending.single.succeed();
        await pending;
        expect(controller.isLoading(section), isFalse);
      },
    );
  }

  test('superseded settings do not launch obsolete section reads', () async {
    repository.gateSettings = true;
    final first = controller.refreshCore(account: 'user');
    final second = controller.refreshCore(account: 'user');
    repository.settings.last.complete(_setting());
    await second;
    repository.settings.first.complete(_setting());
    await first;
    for (final section in DashboardSection.values) {
      expect(
        repository.calls[section],
        section == DashboardSection.recommendEvents ||
                section == DashboardSection.recommendPlaces
            ? null
            : 1,
        reason: '$section',
      );
    }
    expect(DashboardSection.values.where(controller.isLoading), isEmpty);
  });

  test(
    'current failures remain visible and a fresh retry can clear them',
    () async {
      repository.target = DashboardSection.recommendEvents;
      final first = controller.retrySection(
        section: DashboardSection.recommendEvents,
        account: 'user',
      );
      await Future<void>.delayed(Duration.zero);
      repository.pending.single.fail();
      await first;
      expect(controller.hasFailed(DashboardSection.recommendEvents), true);
      final retry = controller.retrySection(
        section: DashboardSection.recommendEvents,
        account: 'user',
      );
      repository.pending.last.succeed();
      await retry;
      expect(controller.hasFailed(DashboardSection.recommendEvents), false);
      expect(controller.isLoading(DashboardSection.recommendEvents), isFalse);
    },
  );
}
