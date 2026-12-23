import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';

void main() {
  testWidgets('shared points editor keeps the proposal bounds and wording', (
    tester,
  ) async {
    PointRecordPreview? proposed;
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                proposed = await showPointRecordDialog(
                  context,
                  PointRecordPreview(description: 'Shared points', value: -1),
                  isNew: true,
                  proposal: true,
                );
              },
              child: const Text('Open proposal'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open proposal'));
    await tester.pumpAndSettle();
    final amount = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == loc.recordValue,
    );
    final submit = find.widgetWithText(
      ElevatedButton,
      loc.ledgerSubmitProposal,
    );
    await tester.enterText(amount, '2147483649');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text(loc.recordInputInvalid), findsOneWidget);
    expect(proposed, isNull);
    await tester.enterText(amount, '2147483648');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(proposed?.value, -2147483648);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets(
    'save stays above the keyboard and restores the source viewport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 660);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final scroll = ScrollController(initialScrollOffset: 320);
      addTearDown(scroll.dispose);
      final loc = lookupAppLocalizations(const Locale('en'));
      final write = Completer<void>();
      final received = <AccountingPreview>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Column(
              children: [
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showAccountingRecordDialog(
                      context,
                      AccountingPreview(
                        description: 'Existing draft',
                        value: -1200.1234,
                        currency: 'TWD',
                        exchangeRate: null,
                        secondaryCategory: 'Coffee',
                      ),
                      onSave: (record) {
                        received.add(record);
                        return write.future;
                      },
                    ),
                    child: const Text('Edit entry'),
                  ),
                ),
                const Text('Active filter'),
                Expanded(
                  child: ListView.builder(
                    controller: scroll,
                    itemExtent: 48,
                    itemCount: 60,
                    itemBuilder: (_, index) => Text('Row $index'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.tap(find.text('Edit entry'));
      await tester.pumpAndSettle();
      final secondary = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == loc.recordSecondaryCategory,
      );
      expect(secondary, findsOneWidget);
      expect(tester.widget<TextField>(secondary).controller!.text, 'Coffee');
      tester.view.viewInsets = const FakeViewPadding(bottom: 310);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(ElevatedButton, loc.save);
      expect(tester.getBottomRight(save).dy, lessThan(350));
      await tester.tap(save);
      await tester.tap(save);
      await tester.pump();
      expect(received.single.value, -1200.1234);
      expect(received.single.secondaryCategory, 'Coffee');
      expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
      write.complete();
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Active filter'), findsOneWidget);
      expect(scroll.offset, 320);
      expect(tester.takeException(), isNull);
    },
  );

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
      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text(loc.recordInputInvalid), findsOneWidget);
      expect(received, isEmpty);
      expect(
        tester.getTopLeft(field(loc.recordValue)).dy,
        lessThan(tester.getTopLeft(field(loc.description)).dy),
      );
      await tester.enterText(field(loc.description), 'New record');
      await tester.enterText(
        field(loc.recordValue),
        isAccounting ? '1200.1234' : '1200',
      );
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(find.text(loc.unknownError), findsOneWidget);
      expect(find.text('New record'), findsOneWidget);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(received, [
        isAccounting ? -1200.1234 : 1200,
        isAccounting ? -1200.1234 : 1200,
      ]);
    });
  }
}
