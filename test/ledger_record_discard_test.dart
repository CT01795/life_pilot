import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  final prompt = find.widgetWithText(AlertDialog, loc.eventDraftLeaveTitle);
  final description = find.byWidgetPredicate(
    (widget) =>
        widget is TextField && widget.decoration?.labelText == loc.description,
  );

  for (final proposal in [false, true]) {
    testWidgets(
      'unchanged exits, dirty draft stays or discards (proposal=$proposal)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(350, 480);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final record = AccountingPreview(
          description: 'Original memo',
          value: -12,
          currency: 'TWD',
          exchangeRate: null,
        );
        final results = <AccountingPreview?>[];
        var writes = 0;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async => results.add(
                    await showAccountingRecordDialog(
                      context,
                      record,
                      proposal: proposal,
                      onSave: (_) async {
                        writes++;
                      },
                    ),
                  ),
                  child: const Text('Open ledger editor'),
                ),
              ),
            ),
          ),
        );
        Future<void> open() async {
          await tester.tap(find.text('Open ledger editor'));
          await tester.pumpAndSettle();
        }

        await open();
        await tester.tap(find.widgetWithText(TextButton, loc.cancel));
        await tester.pumpAndSettle();
        expect(prompt, findsNothing);
        expect(results, [null]);

        await open();
        await tester.ensureVisible(description);
        await tester.enterText(description, 'Edited memo');
        await tester.pumpAndSettle();
        final editorScroll = find
            .ancestor(of: description, matching: find.byType(Scrollable))
            .first;
        final position = tester.state<ScrollableState>(editorScroll).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        final offset = position.pixels;
        expect(offset, greaterThan(0));
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(prompt, findsOneWidget);
        expect(
          find.descendant(of: prompt, matching: find.text(loc.save)),
          findsNothing,
        );
        expect(
          find.descendant(
            of: prompt,
            matching: find.text(loc.ledgerSubmitProposal),
          ),
          findsNothing,
        );
        final discard = proposal
            ? loc.ledgerDiscardUnsentProposal
            : loc.eventDraftDiscard;
        expect(
          find.descendant(of: prompt, matching: find.text(discard)),
          findsOneWidget,
        );

        await tester.tap(
          find.widgetWithText(FilledButton, loc.eventDraftKeepEditing),
        );
        await tester.pumpAndSettle();
        expect(prompt, findsNothing);
        expect(position.pixels, offset);
        expect(
          tester.widget<TextField>(description).controller!.text,
          'Edited memo',
        );
        expect(writes, 0);

        await tester.tap(find.widgetWithText(TextButton, loc.cancel));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, discard));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(results, [null, null]);
        expect(record.description, 'Original memo');
        expect(writes, 0);
      },
    );
  }

  testWidgets(
    'invalidation closes a dirty points editor and confirmation only',
    (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final valid = ValueNotifier(true);
      addTearDown(valid.dispose);
      PointRecordPreview? result;
      var returned = false;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showPointRecordDialog(
                    context,
                    PointRecordPreview(
                      description: 'Original points',
                      value: 3,
                    ),
                    scope: (changes: valid, isCurrent: () => valid.value),
                  );
                  returned = true;
                },
                child: const Text('Open points editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open points editor'));
      await tester.pumpAndSettle();
      await tester.enterText(description, 'Unsaved points');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, loc.cancel));
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
      unawaited(
        navigator.currentState!.push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Sign-in prompt')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      valid.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
      expect(find.text('Sign-in prompt'), findsOneWidget);
      expect(returned, isTrue);
      expect(result, isNull);
    },
  );
}
