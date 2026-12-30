import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';

void main() {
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
