import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  testWidgets('category and search scope reject a late older account list', (
    tester,
  ) async {
    final old = Completer<List<String>>();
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
                  isCurrent: () => true,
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
