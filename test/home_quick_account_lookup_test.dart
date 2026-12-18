import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_account_lookup.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  testWidgets('a successful read with no saved choice may open the picker', (
    tester,
  ) async {
    var reads = 0;
    var picks = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final choice = await resolveHomeQuickAccount<({String? id})>(
                  context,
                  scope: (
                    changes: const AlwaysStoppedAnimation(true),
                    isCurrent: () => true,
                  ),
                  read: () async {
                    if (++reads == 1) throw StateError('read failed');
                    return (id: null);
                  },
                );
                if (choice != null && choice.id == null) picks++;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(picks, 0);
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    expect(picks, 0);
    reads = 0;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(picks, 1);
    expect(find.text(loc.ledgerQuickAccountMissing), findsNothing);
  });

  for (final outcome in ['retry', 'missing', 'lock']) {
    testWidgets('quick account lookup handles $outcome', (tester) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final reads = <String>[];
      const chosenId = 'wallet';
      String? opened;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  opened = await resolveHomeQuickAccount<String>(
                    context,
                    scope: (changes: active, isCurrent: () => active.value),
                    read: () async {
                      reads.add(chosenId);
                      if (outcome == 'missing') return null;
                      if (reads.length == 1) throw StateError('read failed');
                      return chosenId;
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      if (outcome == 'retry') {
        await tester.tap(find.text(loc.retry));
        await tester.pumpAndSettle();
        expect(reads, [chosenId, chosenId]);
        expect(opened, chosenId);
      } else if (outcome == 'lock') {
        expect(find.byType(AlertDialog), findsOneWidget);
        active.value = false;
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(reads, [chosenId]);
        expect(opened, isNull);
      } else {
        expect(find.text(loc.ledgerQuickAccountMissing), findsOneWidget);
        expect(find.text(loc.retry), findsNothing);
        expect(reads, [chosenId]);
        expect(opened, isNull);
      }
    });
  }
}
