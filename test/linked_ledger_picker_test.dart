import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  testWidgets('invalidating scope closes picker and nested account form only', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final nav = GlobalKey<NavigatorState>();
    final loc = lookupAppLocalizations(const Locale('en'));
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: nav,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final account = await showLinkedLedgerPicker<String>(
                  context,
                  points: false,
                  load: (_, _, _, _) async => ['Private account'],
                  create: (draft) async => fail('should not create an account'),
                  idOf: (row) => row,
                  nameOf: (row) => row,
                  scope: (changes: active, isCurrent: () => active.value),
                );
                expect(account, isNull);
                finished = true;
              },
              child: const Text('Open picker'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.accountNew));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNWidgets(2));
    nav.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Sign in'))),
    );
    await tester.pumpAndSettle();
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    expect(finished, isTrue);
  });

  testWidgets('category and search scope reject a late older account list', (
    tester,
  ) async {
    final old = Completer<List<String>>();
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    final calls = <(AccountCategory, String)>[];
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open picker'),
              onPressed: () async {
                selected = await showLinkedLedgerPicker<String>(
                  context,
                  points: true,
                  load: (category, search, offset, limit) {
                    calls.add((category, search));
                    return category == AccountCategory.personal
                        ? old.future
                        : Future.value([
                            search.isEmpty ? 'team account' : 'filtered team',
                          ]);
                  },
                  create: (draft) async => draft.name,
                  idOf: (row) => row,
                  nameOf: (row) => row,
                  scope: (changes: active, isCurrent: () => active.value),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open picker'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final locale = lookupAppLocalizations(const Locale('en'));
    await tester.tap(find.text(locale.pointGroup));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'filter');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    old.complete(['stale personal account']);
    await tester.pumpAndSettle();
    expect(find.text('stale personal account'), findsNothing);
    expect(calls, [
      (AccountCategory.personal, ''),
      (AccountCategory.project, ''),
      (AccountCategory.project, 'filter'),
    ]);
    await tester.tap(find.text('filtered team'));
    await tester.pumpAndSettle();
    expect(selected, 'filtered team');
  });
}
