import 'dart:async';
import 'support/dashboard_recommendation_test_mixin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/dashboard/dashboard_setting.dart';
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
    const AccountingDashboardSummary.empty(),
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
  setUp(() {
    repository = _Repository();
    locale = ProviderLocale(locale: const Locale('en'));
    controller = ControllerDashboard(
      repository: repository,
      localeProvider: locale,
    )..switchAccount('user');
  });
  tearDown(() {
    controller.dispose();
    locale.dispose();
  });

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
      expect(controller.state.todayIncomeExpense, isEmpty);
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
