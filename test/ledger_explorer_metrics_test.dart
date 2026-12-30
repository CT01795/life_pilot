import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';

void main() {
  for (final points in [false, true]) {
    testWidgets(
      'shared ledger filters dispatch the correct direction (points=$points)',
      (tester) async {
        final search = TextEditingController();
        addTearDown(search.dispose);
        final choices = <bool?>[];
        final loc = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Column(
                children: [
                  WidgetsLedgerPeriodSummary(
                    points: points,
                    currency: points ? null : 'TWD',
                    totals: (positive: 2, negative: -3),
                  ),
                  WidgetsLedgerRecordFilters(
                    searchController: search,
                    points: points,
                    category: null,
                    direction: null,
                    fromDay: null,
                    throughDay: null,
                    onDatesSelected: (_, _) {},
                    onClearAll: () {},
                    onSearchChanged: (_) {},
                    onCategorySelected: (_) {},
                    onDirectionSelected: choices.add,
                  ),
                ],
              ),
            ),
          ),
        );
        final positive = points ? loc.eventPointIncrease : loc.eventIncome;
        final negative = points ? loc.eventPointDecrease : loc.eventExpense;
        expect(find.text(loc.ledgerSummaryScope), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        await tester.tap(find.text(loc.ledgerCurrentFilters));
        await tester.pumpAndSettle();
        expect(
          tester.getTopLeft(find.text(loc.ledgerSummaryTitle)).dy,
          lessThan(tester.getTopLeft(find.byType(TextField)).dy),
        );
        await tester.tap(find.widgetWithText(FilterChip, positive));
        await tester.tap(find.widgetWithText(FilterChip, negative));
        expect(choices, [true, false]);
        expect(
          find.text('-1 ${points ? loc.pointsUnit : 'TWD'}'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shared totals display units and negative net (points=$points)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SizedBox.shrink(key: Key('metrics-host')),
          ),
        );
        final context = tester.element(find.byKey(const Key('metrics-host')));
        final loc = AppLocalizations.of(context)!;
        final colors = Theme.of(context).colorScheme;
        final unit = points ? loc.pointsUnit : 'TWD';
        final metrics = buildLedgerExplorerMetrics(
          context,
          points: points,
          currency: 'TWD',
          totals: (positive: 1200, negative: -1225),
        );
        expect(metrics.map((m) => m.value), [
          '1,200 $unit',
          '1,225 $unit',
          '-25 $unit',
        ]);
        expect(metrics.last.color, colors.error);
        expect(
          buildLedgerExplorerMetrics(context, points: points, totals: null),
          isEmpty,
        );
      },
    );
  }
}
