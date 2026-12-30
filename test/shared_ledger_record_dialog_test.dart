import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';

void main() {
  for (final isNew in [true, false]) {
    testWidgets('currency picker changes only the entry draft (new=$isNew)', (
      tester,
    ) async {
      final loc = lookupAppLocalizations(const Locale('en'));
      final saved = <AccountingPreview>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAccountingRecordDialog(
                  context,
                  AccountingPreview(
                    description: 'Coffee',
                    value: -12.3456,
                    currency: 'USD',
                    exchangeRate: null,
                  ),
                  isNew: isNew,
                  defaultCurrency: 'TWD',
                  quickEntry: (account: 'Travel wallet', temporary: true),
                  onSave: (row) async => saved.add(row),
                ),
                child: const Text('Open entry'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open entry'));
      await tester.pumpAndSettle();
      final entryCurrency = find.text(loc.ledgerEntryCurrency);
      final picker = find.byWidgetPredicate(
        (widget) =>
            widget is AlertDialog &&
            widget.title is Text &&
            (widget.title! as Text).data == loc.ledgerEntryCurrency,
      );
      final mainCurrency = find.text(loc.ledgerAccountMainCurrency);
      final amount = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == loc.recordValue,
      );
      if (isNew) await tester.enterText(amount, '12.3456');
      final summary = find.byKey(const ValueKey('ledger-quick-entry-summary'));
      Finder summaryText(String text) =>
          find.descendant(of: summary, matching: find.text(text));
      await tester.pumpAndSettle();
      expect(summaryText('Travel wallet'), findsOneWidget);
      expect(summaryText(loc.dashboardAccountOneEntry), findsOneWidget);
      expect(summaryText('${loc.eventExpense} · 12.3456 USD'), findsOneWidget);
      InputDecoration amountDecoration() =>
          tester.widget<TextField>(amount).decoration!;
      expect(
        find.descendant(of: amount, matching: find.text('USD')),
        findsOneWidget,
      );
      await tester.enterText(amount, '0');
      await tester.pumpAndSettle();
      expect(amountDecoration().errorText, loc.ledgerAmountInvalid);
      await tester.enterText(amount, '12.3456');
      await tester.pumpAndSettle();
      for (final label in [loc.eventIncome, loc.eventExpense]) {
        await tester.ensureVisible(find.widgetWithText(ChoiceChip, label));
        await tester.tap(find.widgetWithText(ChoiceChip, label));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(amount).controller!.text, '12.3456');
        expect(summaryText('$label · 12.3456 USD'), findsOneWidget);
      }
      Future<void> openPicker() async {
        await tester.ensureVisible(entryCurrency);
        await tester.tap(entryCurrency);
        await tester.pumpAndSettle();
        expect(picker, findsOneWidget);
      }

      expect(find.text('TWD'), findsOneWidget);
      expect(
        tester.getTopLeft(entryCurrency).dy,
        tester.getTopLeft(mainCurrency).dy,
      );
      await tester.tap(mainCurrency);
      await tester.pumpAndSettle();
      expect(picker, findsNothing);
      await openPicker();
      final usd = find.descendant(
        of: picker,
        matching: find.widgetWithText(ListTile, 'USD'),
      );
      expect(tester.widget<ListTile>(usd).selected, isTrue);
      final search = find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.decoration?.labelText == loc.ledgerCurrencyCodeSearch,
      );
      await tester.enterText(search, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text(loc.ledgerCurrencyNoMatches), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: picker,
          matching: find.widgetWithText(TextButton, loc.cancel),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: amount, matching: find.text('USD')),
        findsOneWidget,
      );
      expect(saved, isEmpty);
      await openPicker();
      await tester.enterText(search, ' jpy ');
      await tester.pumpAndSettle();
      expect(usd, findsNothing);
      await tester.tap(
        find.descendant(
          of: picker,
          matching: find.widgetWithText(ListTile, 'JPY'),
        ),
      );
      await tester.pumpAndSettle();
      expect(saved, isEmpty);
      expect(
        find.descendant(of: amount, matching: find.text('JPY')),
        findsOneWidget,
      );
      expect(find.text('TWD'), findsOneWidget);
      final amountText = tester.widget<TextField>(amount).controller!.text;
      expect(amountText, '12.3456');
      expect(summaryText('${loc.eventExpense} · 12.3456 JPY'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, loc.save));
      await tester.pumpAndSettle();
      expect(saved.single.currency, 'JPY');
      expect(saved.single.value, -12.3456);
    });
  }

  testWidgets('shared points editor keeps the proposal bounds and wording', (
    tester,
  ) async {
    PointRecordPreview? proposed;
    var attempts = 0;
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
                  quickEntry: (account: 'Shared trip', temporary: false),
                  onSave: (_) async {
                    if (++attempts == 1) throw StateError('try again');
                  },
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
    expect(find.text(loc.ledgerEntryCurrency), findsNothing);
    expect(find.text(loc.ledgerAccountMainCurrency), findsNothing);
    final amount = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == loc.recordValue,
    );
    final submit = find.widgetWithText(
      ElevatedButton,
      loc.ledgerSubmitProposal,
    );
    expect(
      find.descendant(of: amount, matching: find.text(loc.pointsUnit)),
      findsOneWidget,
    );
    await tester.enterText(amount, '1.5');
    await tester.pumpAndSettle();
    expect(find.text(loc.ledgerPointsInvalid), findsOneWidget);
    expect(tester.widget<TextField>(amount).controller!.text, '1.5');
    await tester.enterText(amount, '2147483648');
    final addPoints = find.widgetWithText(ChoiceChip, loc.eventPointIncrease);
    await tester.ensureVisible(addPoints);
    await tester.tap(addPoints);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text(loc.ledgerPointsProposalLimit), findsOneWidget);
    expect(proposed, isNull);
    expect(attempts, 0);
    final deductPoints = find.widgetWithText(
      ChoiceChip,
      loc.eventPointDecrease,
    );
    await tester.ensureVisible(deductPoints);
    await tester.tap(deductPoints);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(amount).controller!.text, '2147483648');
    expect(find.text(loc.ledgerPointsProposalLimit), findsNothing);
    expect(find.text('Shared trip'), findsOneWidget);
    expect(find.text(loc.ledgerSharedAccount), findsOneWidget);
    expect(
      find.text('${loc.eventPointDecrease} · 2147483648 ${loc.pointsUnit}'),
      findsOneWidget,
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(proposed, isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(tester.widget<TextField>(amount).controller!.text, '2147483648');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(proposed?.value, -2147483648);
    expect(attempts, 2);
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
                      quickEntry: (account: 'Taipei wallet', temporary: true),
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
      expect(
        tester.getBottomRight(find.text('Taipei wallet')).dy,
        lessThan(tester.getTopLeft(save).dy),
      );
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
      'category picker edits only the current draft (accounting=$isAccounting)',
      (tester) async {
        final loc = lookupAppLocalizations(const Locale('en'));
        final saved = <(String, String?)>[];
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    if (isAccounting) {
                      showAccountingRecordDialog(
                        context,
                        AccountingPreview(
                          description: 'Category draft',
                          value: -10,
                          currency: 'TWD',
                          primaryCategory: 'food',
                          secondaryCategory: 'Coffee',
                          exchangeRate: null,
                        ),
                        proposal: true,
                        onSave: (row) async => saved.add((
                          row.primaryCategory,
                          row.secondaryCategory,
                        )),
                      );
                    } else {
                      showPointRecordDialog(
                        context,
                        PointRecordPreview(
                          description: 'Category draft',
                          value: -10,
                          primaryCategory: 'arts',
                          secondaryCategory: 'Coffee',
                        ),
                        onSave: (row) async => saved.add((
                          row.primaryCategory,
                          row.secondaryCategory,
                        )),
                      );
                    }
                  },
                  child: const Text('Open category draft'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open category draft'));
        await tester.pumpAndSettle();
        final categoryField = find.widgetWithText(
          ListTile,
          loc.recordPrimaryCategory,
        );
        final oldLabel = isAccounting
            ? loc.recordCategoryFood
            : loc.recordCategoryArts;
        final picker = find.byWidgetPredicate(
          (widget) =>
              widget is AlertDialog &&
              widget.title is Text &&
              (widget.title! as Text).data == loc.recordPrimaryCategory,
        );
        Future<void> openCategory() async {
          await tester.ensureVisible(categoryField);
          await tester.tap(categoryField);
          await tester.pumpAndSettle();
          expect(picker, findsOneWidget);
        }

        Finder row(String title) => find.descendant(
          of: picker,
          matching: find.widgetWithText(ListTile, title),
        );
        await openCategory();
        expect(
          find.descendant(
            of: picker,
            matching: find.text(
              isAccounting ? loc.eventExpense : loc.eventPointDecrease,
            ),
          ),
          findsOneWidget,
        );
        expect(tester.widget<ListTile>(row(oldLabel)).selected, isTrue);
        expect(row(loc.recordCategoryUncategorized), findsOneWidget);
        if (isAccounting) {
          expect(row(loc.recordCategorySalary), findsNothing);
          expect(row(loc.recordCategoryReserved), findsNothing);
        }
        await tester.tap(
          find.descendant(
            of: picker,
            matching: find.widgetWithText(TextButton, loc.cancel),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, oldLabel), findsOneWidget);
        expect(saved, isEmpty);

        final positive = find.widgetWithText(
          ChoiceChip,
          isAccounting ? loc.eventIncome : loc.eventPointIncrease,
        );
        await tester.ensureVisible(positive);
        await tester.tap(positive);
        await tester.pumpAndSettle();
        await openCategory();
        expect(
          find.descendant(
            of: picker,
            matching: find.text(
              isAccounting ? loc.eventIncome : loc.eventPointIncrease,
            ),
          ),
          findsOneWidget,
        );
        final choice = row(
          isAccounting ? loc.recordCategorySalary : loc.recordCategoryFitness,
        );
        if (isAccounting) expect(row(loc.recordCategoryFood), findsNothing);
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pumpAndSettle();
        expect(saved, isEmpty);
        await tester.tap(
          find.widgetWithText(
            ElevatedButton,
            isAccounting ? loc.ledgerSubmitProposal : loc.save,
          ),
        );
        await tester.pumpAndSettle();
        expect(saved, [(isAccounting ? 'salary' : 'fitness', 'Coffee')]);
      },
    );

    for (final pickingTime in [false, true]) {
      testWidgets(
        'ledger form closes its picker on scope change (accounting=$isAccounting, time=$pickingTime)',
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
          final dateField = find.text(
            pickingTime ? loc.recordTime : loc.recordDate,
          );
          await tester.ensureVisible(dateField);
          await tester.tap(dateField);
          await tester.pumpAndSettle();
          final picker = find.byType(
            pickingTime ? TimePickerDialog : DatePickerDialog,
            skipOffstage: false,
          );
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
    }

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
