import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/controller_ledger_overview_opening.dart';
import 'package:life_pilot/accounting/widgets_ledger_overview_navigation.dart';

void main() {
  testWidgets(
    'overview serializes opening and refreshes only the changed account',
    (tester) async {
      final opening = ControllerLedgerOverviewOpening();
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final refreshed = <String>[];
      final navigator = GlobalKey<NavigatorState>();
      late void Function(String) open;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Scaffold(
            body: Builder(
              builder: (context) {
                open = (id) => openLedgerOverviewDetail(
                  context: context,
                  opening: opening,
                  scope: (changes: active, isCurrent: () => active.value),
                  refreshAccount: () async => refreshed.add(id),
                  buildDetail: (changed) => Scaffold(
                    appBar: AppBar(title: Text(id)),
                    body: TextButton(
                      onPressed: () {
                        changed();
                        navigator.currentState!.pop();
                      },
                      child: const Text('Save'),
                    ),
                  ),
                );
                return const Text('Overview');
              },
            ),
          ),
        ),
      );
      open('First');
      open('Second');
      await tester.pumpAndSettle();
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second', skipOffstage: false), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(refreshed, isEmpty);

      open('Second');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(refreshed, ['Second']);

      open('First');
      active.value = false;
      await tester.pumpAndSettle();
      expect(find.text('First', skipOffstage: false), findsNothing);
      expect(find.text('Overview'), findsOneWidget);
      expect(refreshed, ['Second']);
    },
  );
}
