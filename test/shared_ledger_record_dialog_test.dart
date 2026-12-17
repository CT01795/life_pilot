import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';

void main() {
  for (final isAccounting in [true, false]) {
    testWidgets(
      'ledger form closes its date picker on scope change (accounting=$isAccounting)',
      (tester) async {
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        final nav = GlobalKey<NavigatorState>();
        final date = DateTime(2026, 12, 1);
        Object? result;
        var closed = false;
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: nav,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    final scope = (
                      changes: active,
                      isCurrent: () => active.value,
                    );
                    result = isAccounting
                        ? await showAccountingRecordDialog(
                            context,
                            AccountingPreview(
                              description: 'Old account draft',
                              value: -1,
                              currency: 'TWD',
                              exchangeRate: null,
                              date: date,
                            ),
                            scope: scope,
                          )
                        : await showPointRecordDialog(
                            context,
                            PointRecordPreview(
                              description: 'Old account draft',
                              value: 1,
                              date: date,
                            ),
                            scope: scope,
                          );
                    closed = true;
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final loc = lookupAppLocalizations(const Locale('en'));
        final dateField = find.text(loc.recordDate);
        await tester.ensureVisible(dateField);
        await tester.tap(dateField);
        await tester.pumpAndSettle();
        final picker = find.byType(DatePickerDialog, skipOffstage: false);
        expect(picker, findsOneWidget);
        nav.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign in')),
          ),
        );
        await tester.pumpAndSettle();
        active.value = false;
        await tester.pumpAndSettle();
        expect(picker, findsNothing);
        expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
        expect(find.text('Sign in'), findsOneWidget);
        expect(closed, isTrue);
        expect(result, isNull);
      },
    );

    testWidgets('shared ledger form validates, retains inputs on failure '
        'and retries (accounting=$isAccounting)', (tester) async {
      final received = <num>[];
      final now = DateTime(2026, 12, 1, 9, 45);
      Future<void> save(String description, num amount, DateTime? date) async {
        expect(description, 'New record');
        expect(date, now);
        received.add(amount);
        if (received.length == 1) throw StateError('save failed');
      }

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () {
                    if (isAccounting) {
                      showAccountingRecordDialog(
                        context,
                        AccountingPreview(
                          description: '',
                          value: -1,
                          currency: 'TWD',
                          exchangeRate: null,
                          date: now,
                        ),
                        isNew: true,
                        onSave: (draft) =>
                            save(draft.description, draft.value, draft.date),
                      );
                    } else {
                      showPointRecordDialog(
                        context,
                        PointRecordPreview(
                          description: '',
                          value: 1,
                          date: now,
                        ),
                        isNew: true,
                        onSave: (draft) =>
                            save(draft.description, draft.value, draft.date),
                      );
                    }
                  },
                  child: const Text('Open'),
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      final loc = AppLocalizations.of(tester.element(dialog))!;
      final saveButton = find.widgetWithText(ElevatedButton, loc.save);
      final fields = find.descendant(
        of: dialog,
        matching: find.byType(TextField),
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text(loc.recordInputInvalid), findsOneWidget);
      expect(received, isEmpty);
      await tester.enterText(fields.at(0), 'New record');
      await tester.enterText(fields.at(1), '1200');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text(loc.unknownError), findsOneWidget);
      expect(find.text('New record'), findsOneWidget);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(received, [
        isAccounting ? -1200 : 1200,
        isAccounting ? -1200 : 1200,
      ]);
    });
  }
}
