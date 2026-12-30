import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';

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
              WidgetsLedgerRecordSliver(
                recordCount: count,
                recordIdAt: (i) => '$i',
                groupAt: (i) =>
                    ledgerRecordDayGroup(rows[i].date, rows[i].category),
                recordBuilder: (_, i, _, _) => Text('record $i'),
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
                WidgetsLedgerRecordSliver(
                  recordCount: 300,
                  recordIdAt: (i) => '$i',
                  groupAt: (_) => (day: null, reserved: false),
                  footer: LedgerAccountFooter.more,
                  onLoadMore: () => pageRequests++,
                  recordBuilder: (_, index, _, _) {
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

  testWidgets('read-only expansion follows surviving IDs and resets by scope', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    var edits = 0;
    var deletes = 0;
    final remaining = List.generate(50, (i) => 'row $i');
    final original = ['Train', 'Bonus', ...remaining];
    const notes = 'Train\nFull notes from the original entry.';
    Future<void> show(List<String> ids, {int scope = 0}) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: CustomScrollView(
            key: ValueKey(scope),
            controller: scroll,
            slivers: [
              WidgetsLedgerRecordSliver(
                recordCount: ids.length,
                recordIdAt: (i) => ids[i],
                groupAt: (_) => (day: null, reserved: false),
                footer: LedgerAccountFooter.hidden,
                onLoadMore: () => fail('Expanding a row must not load a page'),
                recordBuilder: (_, i, expanded, toggle) {
                  final id = ids[i];
                  final points = id == 'Bonus';
                  return WidgetsLedgerRecordTile.fromData(
                    data: LedgerRecordTileData(
                      id: id,
                      description: id == 'Train' ? notes : id,
                      date: DateTime(2026, 5, 28, 9, 30),
                      primaryCategory: 'uncategorized',
                      secondaryCategory: id == 'Train' ? 'Local transit' : null,
                      value: points ? 2 : -10.25,
                      points: points,
                      currency: points ? null : 'TWD',
                    ),
                    expanded: expanded,
                    onToggle: toggle,
                    onEdit: () => edits++,
                    onDelete: () => deletes++,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    final fullNotes = find.byWidgetPredicate(
      (w) => w is SelectableText && w.data == notes,
    );
    final secondary = find.text(
      '${loc.secondaryCategoryLabel} · Local transit',
    );
    await show(original);
    expect(find.text('Train'), findsOneWidget);
    expect(find.text('-10.25 TWD'), findsWidgets);
    expect(find.text('+2 ${loc.pointsUnit}'), findsOneWidget);
    expect(fullNotes, findsNothing);
    expect(secondary, findsNothing);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(fullNotes, findsOneWidget);
    expect(secondary, findsOneWidget);
    expect(edits, 0);
    expect(deletes, 0);

    scroll.jumpTo(320);
    await tester.pumpAndSettle();
    await show(original);
    expect(scroll.offset, 320);
    scroll.jumpTo(1600);
    await tester.pumpAndSettle();
    expect(fullNotes, findsNothing);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(fullNotes, findsOneWidget);
    await show(['Bonus', 'Train', ...remaining]);
    expect(fullNotes, findsOneWidget);

    await show(['Bonus', ...remaining]);
    await show(original);
    expect(fullNotes, findsNothing);
    await tester.tap(find.text('Train'));
    await tester.pumpAndSettle();
    expect(fullNotes, findsOneWidget);
    await show(original, scope: 1);
    expect(fullNotes, findsNothing);
  });
}
