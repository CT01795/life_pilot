import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';

void main() {
  testWidgets(
    'dates group across page boundaries without moving reserved rows',
    (tester) async {
      final today = DateTime(2026, 2, 8, 22);
      final yesterday = DateTime(2026, 2, 7);
      final loc = lookupAppLocalizations(const Locale('en'));
      final rows = [
        (date: yesterday, category: 'reserved'),
        (date: today, category: 'food'),
        (date: DateTime(2026, 2, 8, 1).toUtc(), category: 'food'),
        (date: yesterday, category: 'food'),
        (date: null, category: 'food'),
      ];

      Widget page(int count) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              buildLedgerRecordSliver(
                recordCount: count,
                groupAt: (i) =>
                    ledgerRecordDayGroup(rows[i].date, rows[i].category),
                recordBuilder: (_, i) => Text('record $i'),
                footer: LedgerAccountFooter.more,
                onLoadMore: () {},
              ),
            ],
          ),
        ),
      );

      await tester.pumpWidget(page(2));
      final format = DateFormat.yMMMEd('en');
      expect(find.text(format.format(today)), findsOneWidget);
      await tester.pumpWidget(page(rows.length));
      expect(find.text(format.format(today)), findsOneWidget);
      expect(find.text(format.format(yesterday)), findsOneWidget);
      expect(find.text(loc.ledgerUndated), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('record 0')).dy,
        lessThan(tester.getTopLeft(find.text('record 1')).dy),
      );
      expect(
        find.text(
          '${loc.recordCategoryReserved} · ${format.format(yesterday)}',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ledger rows are built near the viewport and retain page action',
    (tester) async {
      final built = <int>{};
      var pageRequests = 0;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: CustomScrollView(
              controller: scroll,
              slivers: [
                buildLedgerRecordSliver(
                  recordCount: 300,
                  groupAt: (_) => (day: null, reserved: false),
                  footer: LedgerAccountFooter.more,
                  onLoadMore: () => pageRequests++,
                  recordBuilder: (_, index) {
                    built.add(index);
                    return SizedBox(height: 40, child: Text('record $index'));
                  },
                ),
              ],
            ),
          ),
        ),
      );
      expect(built, contains(0));
      expect(built.length, lessThan(50));
      expect(built, isNot(contains(299)));

      await tester.scrollUntilVisible(
        find.text(loc.clickHereToSeeMore),
        350,
        maxScrolls: 40,
      );
      await tester.tap(find.text(loc.clickHereToSeeMore));
      expect(built, contains(299));
      expect(pageRequests, 1);
    },
  );
}
