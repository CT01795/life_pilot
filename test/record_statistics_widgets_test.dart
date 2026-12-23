import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/model_content_performance.dart';
import 'package:life_pilot/event/page_content_performance.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/record_statistics_formats.dart';
import 'package:life_pilot/record_statistics/page_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_record_statistics.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';
import 'record_statistics_test.dart' show StatisticsTestAuth;
import 'content_performance_and_event_dates_test.dart'
    show PerformanceTestService;

class _Records extends ServiceRecordStatistics {
  int calls = 0;
  int totalCalls = 0;
  @override
  Future<num> readTotal({
    required String owner,
    required DataStorageLocation storage,
    required String accountId,
    required RecordStatisticsKind kind,
    String? currency,
  }) async {
    totalCalls++;
    return 1234.5678;
  }

  @override
  Future<List<Map<String, dynamic>>> read({
    required String owner,
    required DataStorageLocation storage,
    required String accountId,
    required RecordStatisticsKind kind,
    required DateTime now,
    String? currency,
    bool history = false,
    bool Function()? shouldContinue,
  }) async {
    calls++;
    return [
      {'date': DateTime(now.year - 2).toIso8601String(), 'value': 100},
      {
        'date': DateTime(now.year, now.month - 1).toIso8601String(),
        'value': -200,
      },
      {'date': now.toIso8601String(), 'value': 12.3456},
    ];
  }
}

void main() {
  testWidgets(
    'chart closes with its source scope without popping a newer route',
    (tester) async {
      final auth = StatisticsTestAuth();
      final records = _Records();
      final allowed = ValueNotifier(true);
      addTearDown(auth.dispose);
      addTearDown(allowed.dispose);
      final navigator = GlobalKey<NavigatorState>();
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: MaterialApp(
            navigatorKey: navigator,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TextButton(
                onPressed: () => navigator.currentState!.push<void>(
                  MaterialPageRoute(
                    builder: (_) => WidgetsRouteScope(
                      changes: allowed,
                      isCurrent: () => allowed.value,
                      child: Scaffold(
                        body: WidgetsRecordTotals(
                          accountId: 'a',
                          kind: RecordStatisticsKind.points,
                          service: records,
                        ),
                      ),
                    ),
                  ),
                ),
                child: const Text('Open source'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open source'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, loc.recordStatistics));
      await tester.pumpAndSettle();
      expect(find.byType(PageRecordStatistics), findsOneWidget);
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Unrelated route')),
        ),
      );
      await tester.pumpAndSettle();
      allowed.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Unrelated route'), findsOneWidget);
      expect(
        find.byType(PageRecordStatistics, skipOffstage: false),
        findsNothing,
      );
      expect(
        find.byType(WidgetsRecordTotals, skipOffstage: false),
        findsNothing,
      );
    },
  );

  testWidgets('chart ignores repeat opens until the first chart returns', (
    tester,
  ) async {
    final auth = StatisticsTestAuth();
    final records = _Records();
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<ControllerAuth>.value(
        value: auth,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WidgetsRecordTotals(
              accountId: 'a',
              accountName: 'Original account',
              kind: RecordStatisticsKind.accounting,
              service: records,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final loc = lookupAppLocalizations(const Locale('en'));
    final button = find.widgetWithText(TextButton, loc.recordStatistics);
    final open = tester.widget<TextButton>(button).onPressed!;
    open();
    open();
    await tester.pumpAndSettle();
    expect(
      find.byType(PageRecordStatistics, skipOffstage: false),
      findsOneWidget,
    );
    expect(records.calls, 2);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(PageRecordStatistics), findsNothing);

    await tester.tap(button);
    auth.change(account: 'new@example.com');
    await tester.pumpAndSettle();
    expect(
      find.byType(PageRecordStatistics, skipOffstage: false),
      findsNothing,
    );
    expect(
      records.calls,
      2,
      reason: 'Old account chart must not start reading',
    );
  });

  for (final kind in RecordStatisticsKind.values) {
    testWidgets('$kind totals use shared locale formatting without reloading', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = StatisticsTestAuth();
      addTearDown(auth.dispose);
      final records = _Records();
      Widget page(String language) =>
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.5)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: WidgetsRecordTotals(
                      accountId: 'a',
                      kind: kind,
                      total: -1234.5678,
                      currency: 'TWD',
                      service: records,
                    ),
                  ),
                ),
              ),
            ),
          );
      for (final language in ['en', 'zh', 'ja', 'ko', 'en']) {
        final formats = RecordStatisticsFormats.forLocale(language);
        await tester.pumpWidget(page(language));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(WidgetsRecordTotals));
        final loc = AppLocalizations.of(context)!;
        expect(
          RecordStatisticsFormats.forLocale(loc.localeName),
          same(formats),
        );
        final points = kind == RecordStatisticsKind.points;
        const number = -87.6544;
        final expected =
            '${NumberFormat('#,##0.####', loc.localeName).format(number)} ${points ? loc.pointsUnit : 'TWD'}';
        expect(find.text(expected), findsOneWidget);
        expect(
          tester.widget<Text>(find.text(expected)).style!.color,
          Theme.of(context).colorScheme.error,
        );
        final todayAndMonth =
            '${formats.value(12.3456)} ${points ? loc.pointsUnit : 'TWD'}';
        expect(find.text(todayAndMonth), findsNWidgets(2));
        expect(
          find.text(points ? loc.monthlyPoints : loc.monthlyIncomeExpense),
          findsOneWidget,
        );
        expect(
          find.text(points ? loc.todayPoints : loc.todayIncomeExpense),
          findsOneWidget,
        );
        expect(records.calls, 1);
        expect(records.totalCalls, 0);
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final kind in RecordStatisticsKind.values) {
    testWidgets(
      '$kind account card uses aggregate total and refreshes after changes',
      (tester) async {
        final auth = StatisticsTestAuth();
        addTearDown(auth.dispose);
        final records = _Records();
        Widget page(num total) => ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: WidgetsRecordTotals(
                accountId: 'a',
                kind: kind,
                total: total,
                currency: 'TWD',
                service: records,
              ),
            ),
          ),
        );
        await tester.pumpWidget(page(4321));
        await tester.pumpAndSettle();
        expect(records.calls, 1);
        expect(records.totalCalls, 0);
        expect(find.textContaining('-87.6544'), findsOneWidget);
        expect(find.textContaining('4,321'), findsNothing);
        await tester.pumpWidget(page(5432));
        await tester.pumpAndSettle();
        expect(records.calls, 2);
        expect(records.totalCalls, 0);
        expect(find.textContaining('-87.6544'), findsOneWidget);
        expect(find.textContaining('5,432'), findsNothing);
        expect(tester.takeException(), null);
      },
    );
  }
  for (final language in ['zh', 'en', 'ja', 'ko']) {
    testWidgets('$language: narrow summary and chart switch have no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = StatisticsTestAuth();
      addTearDown(auth.dispose);
      final records = _Records();
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>.value(
          value: auth,
          child: MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: WidgetsRecordTotals(
                    accountId: 'a',
                    accountName: 'My account',
                    kind: RecordStatisticsKind.accounting,
                    currency: 'TWD',
                    service: records,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(WidgetsRecordTotals));
      final loc = AppLocalizations.of(context)!;
      expect(find.text(loc.totalIncomeExpense), findsOneWidget);
      expect(find.text(loc.monthlyIncomeExpense), findsOneWidget);
      expect(find.text(loc.todayIncomeExpense), findsOneWidget);
      expect(find.textContaining('-87.6544'), findsOneWidget);
      expect(tester.takeException(), null);
      await tester.tap(find.text(loc.recordStatistics));
      await tester.pumpAndSettle();
      expect(find.byType(PageRecordStatistics), findsOneWidget);
      final contextOnChart = tester.element(find.byType(PageRecordStatistics));
      final localizations = MaterialLocalizations.of(contextOnChart);
      final formats = RecordStatisticsFormats.forLocale(loc.localeName);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('record-statistics-period-net')),
            )
            .data,
        '${formats.value(-187.6544)} TWD',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('record-statistics-account-total')),
            )
            .data,
        '${loc.statisticsAccountTotal} · ${formats.value(-87.6544)} TWD',
      );
      expect(records.calls, 2);
      final now = DateTime.now();
      final currentMonth = DateTime(now.year, now.month);
      final previousMonth = DateTime(currentMonth.year, currentMonth.month - 1);
      final chartMonths = [
        for (var i = 0; i < 12; i++)
          DateTime(currentMonth.year, currentMonth.month - i),
      ];
      for (final month in chartMonths) {
        final target = find.byKey(ValueKey(('record-chart-month', month)));
        final box = tester.getRect(target);
        expect(box.left, greaterThanOrEqualTo(0));
        expect(box.right, lessThanOrEqualTo(320));
        expect(
          tester
              .widget<Text>(find.byKey(ValueKey(('record-axis-month', month))))
              .data,
          localizations.formatDecimal(month.month),
        );
      }
      expect(
        tester
            .getCenter(
              find.byKey(ValueKey(('record-chart-month', currentMonth))),
            )
            .dx,
        greaterThan(
          tester
              .getCenter(
                find.byKey(ValueKey(('record-chart-month', previousMonth))),
              )
              .dx,
        ),
      );
      expect(find.byType(ChoiceChip), findsNWidgets(2));
      final monthly = find.widgetWithText(ChoiceChip, loc.monthlyNet);
      await tester.ensureVisible(monthly);
      await tester.tap(monthly);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(monthly).selected, isTrue);

      final monthTarget = find.byKey(
        ValueKey(('record-chart-month', previousMonth)),
      );
      await tester.ensureVisible(monthTarget);
      await tester.tap(monthTarget);
      await tester.pumpAndSettle();
      final value = find.byKey(ValueKey(('record-chart-value', previousMonth)));
      await tester.ensureVisible(value);
      expect(
        find.text(DateFormat.yMMM(loc.localeName).format(previousMonth)),
        findsOneWidget,
      );
      final negativeChartValue = tester.widget<Text>(value);
      expect(negativeChartValue.data, '-200 TWD');
      final errorColor = Theme.of(contextOnChart).colorScheme.error;
      expect(negativeChartValue.style!.color, errorColor);
      expect(tester.widget<Semantics>(monthTarget).properties.selected, isTrue);

      final cumulative = find.widgetWithText(ChoiceChip, loc.cumulativeMonthly);
      await tester.ensureVisible(cumulative);
      await tester.tap(cumulative);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(value).data, '-100 TWD');
      expect(records.calls, 2); // UI changes never redownload history.
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets(
      '$language: author performance link target and counters render on narrow screen',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final auth = StatisticsTestAuth();
        addTearDown(auth.dispose);
        final service = PerformanceTestService();
        await tester.pumpWidget(
          ChangeNotifierProvider<ControllerAuth>.value(
            value: auth,
            child: MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: PageContentPerformance(attractions: true, service: service),
            ),
          ),
        );
        service.pending.single.complete(
          ModelContentPerformance([
            {'name': 'My attraction', 'page_views': 1234},
          ]),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('My attraction'),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('My attraction'), findsOneWidget);
        expect(find.text('1,234/1,234'), findsOneWidget);
        expect(find.textContaining('1,234'), findsWidgets);
        expect(tester.takeException(), null);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
