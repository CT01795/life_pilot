import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

void main() {
  for (final points in [false, true]) {
    testWidgets('date range is a protected draft (points: $points)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(330, 690));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final loc = lookupAppLocalizations(const Locale('en'));
      final search = TextEditingController(text: 'Tea');
      final source = ValueNotifier(true);
      final navigator = GlobalKey<NavigatorState>();
      addTearDown(search.dispose);
      addTearDown(source.dispose);
      final state = ControllerLedgerFilters()
        ..applyKeyword('Tea')
        ..selectCategory('food', () {})
        ..selectDirection(true, () {})
        ..selectDates(DateTime(2026, 12, 3), DateTime(2026, 12, 4), () {});
      var queries = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: points ? ThemeData.dark() : ThemeData.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ListView(
                  children: [
                    WidgetsRouteScope(
                      changes: source,
                      // Keep the source page alive to check that a newer route is
                      // not popped when only the date picker becomes invalid.
                      isCurrent: () => true,
                      child: WidgetsLedgerRecordFilters(
                        searchController: search,
                        points: points,
                        category: state.category,
                        direction: state.positive,
                        fromDay: state.fromDay,
                        throughDay: state.throughDay,
                        captureScope: () =>
                            (changes: source, isCurrent: () => source.value),
                        onSearchChanged: (_) {},
                        onCategorySelected: (_) {},
                        onDirectionSelected: (_) {},
                        onDatesSelected: (start, end) => state.selectDates(
                          start,
                          end,
                          () => setState(() => queries++),
                        ),
                        onClearAll: () {},
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text(loc.ledgerCurrentFilters));
      await tester.pumpAndSettle();
      final dates = MaterialLocalizations.of(
        tester.element(find.text(loc.ledgerFilterDates)),
      );
      Future<void> open() async {
        await tester.ensureVisible(find.text(loc.ledgerFilterDates));
        await tester.tap(find.text(loc.ledgerFilterDates));
        await tester.pumpAndSettle();
        expect(find.text(loc.startDate), findsOneWidget);
        expect(find.text(loc.endDate), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      Future<void> tapDay(int day) async {
        final tile = find.bySemanticsLabel(
          dates.formatFullDate(DateTime(2026, 12, day)),
        );
        await tester.ensureVisible(tile);
        await tester.tap(tile);
        await tester.pumpAndSettle();
      }

      await open();
      await tester.tap(find.text(loc.ledgerApplyDates));
      await tester.pumpAndSettle();
      expect(queries, 0);

      await open();
      await tapDay(1);
      await tapDay(7);
      await tester.tap(find.text(loc.cancel));
      await tester.pumpAndSettle();
      expect(state.fromDay, DateTime(2026, 12, 3));
      expect(queries, 0);

      await open();
      await tapDay(1);
      await tapDay(7);
      await tester.tap(find.text(loc.ledgerApplyDates));
      await tester.pumpAndSettle();
      expect(state.fromDay, DateTime(2026, 12, 1));
      expect(state.throughDay, DateTime(2026, 12, 7));
      expect(queries, 1);

      await open();
      await tester.tap(find.text(loc.ledgerClearDates));
      await tester.pumpAndSettle();
      expect(queries, 1);
      await tester.tap(find.text(loc.ledgerApplyDates));
      await tester.pumpAndSettle();
      expect(state.fromDay, isNull);
      expect(state.throughDay, isNull);
      expect(state.keyword, 'tea');
      expect(state.category, 'food');
      expect(state.positive, true);
      expect(queries, 2);

      await open();
      navigator.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Newer route')),
        ),
      );
      await tester.pumpAndSettle();
      source.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Newer route'), findsOneWidget);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.text(loc.ledgerApplyDates), findsNothing);
      expect(queries, 2);
    });
  }

  testWidgets(
    'collapsed filters are removable without changing the entry date',
    (tester) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final search = TextEditingController(text: 'Tea');
      addTearDown(search.dispose);
      final state = ControllerLedgerFilters()
        ..applyKeyword('Tea')
        ..selectCategory('food', () {})
        ..selectDirection(true, () {})
        ..selectDates(DateTime(2026, 12, 3), DateTime(2026, 12, 4), () {});
      final filterRangeLabel = '12/3/2026 – 12/4/2026';
      var queries = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                void apply() => setState(() => queries++);
                return ListView(
                  children: [
                    WidgetsLedgerDetailHeader(
                      periodSummary: const WidgetsLedgerPeriodSummary(
                        points: true,
                        totals: (positive: 0, negative: 0),
                      ),
                      datePicker: const Text('New entry date: 12/10/2026'),
                      onManualEntry: null,
                      loading: false,
                      failed: false,
                      empty: true,
                      filtered: state.hasFilters,
                      onRetry: () {},
                      filters: WidgetsLedgerRecordFilters(
                        searchController: search,
                        points: true,
                        category: state.category,
                        direction: state.positive,
                        fromDay: state.fromDay,
                        throughDay: state.throughDay,
                        onSearchChanged: (text) => state.debounce(text, apply),
                        onCategorySelected: (category) =>
                            state.selectCategory(category, apply),
                        onDirectionSelected: (direction) =>
                            state.selectDirection(direction, apply),
                        onDatesSelected: (start, end) =>
                            state.selectDates(start, end, apply),
                        onClearAll: () => state.clearAll(apply),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      expect(find.text(loc.ledgerSummaryScope), findsOneWidget);
      expect(find.text(loc.ledgerNoFilterMatches), findsOneWidget);
      expect(find.text(filterRangeLabel), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.byTooltip('${loc.clear}: $filterRangeLabel'));
      await tester.pumpAndSettle();
      expect(state.fromDay, isNull);
      expect(state.keyword, 'tea');
      expect(queries, 1);
      await tester.tap(find.text(loc.ledgerClearFilters));
      await tester.pumpAndSettle();
      expect(queries, 2);
      expect(find.text(loc.ledgerNoRecords), findsOneWidget);
      expect(find.text('New entry date: 12/10/2026'), findsOneWidget);
      await tester.tap(find.text(loc.ledgerCurrentFilters));
      await tester.pumpAndSettle();
      expect(find.text(loc.ledgerFilterDates), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    },
  );
}
