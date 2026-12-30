import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/calendar/controller_calendar_ui.dart';
import 'package:life_pilot/calendar/model_calendar_reminder_settings.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/game/translation/service_offline_translation_speech.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/utils/controller_speech_input.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';

Widget _app(WidgetBuilder body) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Builder(builder: body)),
);

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  final expense = LedgerRecordTileData(
    id: 'expense',
    description: 'Train ticket',
    date: DateTime(2025, 4, 12),
    primaryCategory: 'transportation',
    value: -12.3456,
    points: false,
    currency: 'USD',
  );
  testWidgets(
    'offline editor reads full text only with a local voice and cannot dictate',
    (tester) async {
      const channel = MethodChannel('test/verified_editor_voice');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return call.method == 'languages' ? ['en'] : true;
      });
      final speech = ControllerSpeechInput(
        offlineOnly: true,
        offlineSpeech: ServiceOfflineTranslationSpeech(
          channel: channel,
          supported: true,
        ),
      );
      final text = TextEditingController(text: 'Trip 12/4');
      addTearDown(() {
        speech.dispose();
        text.dispose();
        messenger.setMockMethodCallHandler(channel, null);
      });
      await tester.pumpWidget(
        _app(
          (_) => WidgetsSpeechInputField(
            field: 'title',
            label: 'Title',
            textController: text,
            speechController: speech,
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.mic), findsNothing);
      expect(speech.canDictate, isFalse);
      await speech.startListening(
        key: 'title',
        onResult: (_) => fail('dictation called'),
      );
      await tester.tap(find.byIcon(Icons.volume_up));
      await tester.pumpAndSettle();
      final speak = calls.singleWhere((call) => call.method == 'speak');
      expect(speak.arguments['text'], 'Trip 12/4');
      await tester.enterText(find.byType(TextFormField), '今天');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.volume_up), findsNothing);
      expect(text.text, '今天');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  for (final saved in [false, true]) {
    testWidgets(
      'reminder feedback distinguishes a committed write (saved=$saved)',
      (tester) async {
        await tester.pumpWidget(
          _app(
            (context) => TextButton(
              onPressed: () => editCalendarReminderSettings(
                context: context,
                event: EventItem(id: 'entry', name: 'Trip'),
                scope: (
                  changes: const AlwaysStoppedAnimation(true),
                  isCurrent: () => true,
                ),
                save: (_) async =>
                    CalendarReminderSaveResult(settingsSaved: saved),
              ),
              child: const Text('Reminders'),
            ),
          ),
        );
        await tester.tap(find.text('Reminders'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(loc.confirm));
        await tester.pumpAndSettle();
        expect(
          find.text(
            saved
                ? loc.alarmSettingsSavedDeviceNotUpdated
                : loc.alarmUpdateFailed,
          ),
          findsOneWidget,
        );
        expect(find.text('Reminders'), findsOneWidget);
      },
    );
  }

  testWidgets('reminder draft shows the event and cancels without saving', (
    tester,
  ) async {
    final event = EventItem(
      id: 'trip',
      name: 'Museum trip',
      startDate: DateTime(2025, 4, 12),
      endDate: DateTime(2025, 4, 12),
      startTime: const TimeOfDay(hour: 10, minute: 30),
      endTime: const TimeOfDay(hour: 12, minute: 15),
      reminderOptions: [CalendarReminderOption.oneHour],
    );
    final writes = <CalendarReminderSettings>[];
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () => editCalendarReminderSettings(
            context: context,
            event: event,
            scope: (
              changes: const AlwaysStoppedAnimation(true),
              isCurrent: () => true,
            ),
            save: (settings) async {
              writes.add(settings);
              return const CalendarReminderSaveResult(
                settingsSaved: true,
                deviceUpdated: true,
              );
            },
          ),
          child: const Text('Open reminders'),
        ),
      ),
    );
    Future<void> open() async {
      await tester.tap(find.text('Open reminders'));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text(event.name), findsOneWidget);
    expect(find.textContaining('Apr 12, 2025'), findsOneWidget);
    expect(find.textContaining('10:30'), findsOneWidget);
    expect(find.textContaining('12:15'), findsOneWidget);
    final oneHour = find.widgetWithText(
      CheckboxListTile,
      loc.reminderOptionsOneHourBefore,
    );
    expect(tester.widget<CheckboxListTile>(oneHour).value, isTrue);
    final none = find.widgetWithText(ListTile, loc.alarmNoReminder);
    await tester.tap(none);
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(none).selected, isTrue);
    expect(tester.widget<CheckboxListTile>(oneHour).value, isFalse);
    await tester.tap(find.text(loc.cancel));
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    expect(event.reminderOptions, [CalendarReminderOption.oneHour]);
    await open();
    expect(tester.widget<CheckboxListTile>(oneHour).value, isTrue);
    await tester.tap(find.text(loc.calendarRepeatSettings));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, loc.repeatOptionsEveryWeek));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, loc.confirm).hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(writes, isEmpty);
    expect(event.repeatOptions, CalendarRepeatRule.once);
    await tester.tap(none);
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.confirm));
    await tester.pumpAndSettle();
    expect(writes.single.reminders, isEmpty);
    expect(writes.single.repeat, CalendarRepeatRule.everyWeek);
  });

  for (final lock in [false, true]) {
    testWidgets('notification retry never resends settings (lock=$lock)', (
      tester,
    ) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      var writes = 0;
      var deviceRetries = 0;
      await tester.pumpWidget(
        _app(
          (context) => TextButton(
            onPressed: () => editCalendarReminderSettings(
              context: context,
              event: EventItem(id: 'trip', name: 'Trip'),
              scope: (changes: active, isCurrent: () => active.value),
              save: (_) async {
                writes++;
                return CalendarReminderSaveResult(
                  settingsSaved: true,
                  retryDeviceUpdate: () async {
                    deviceRetries++;
                    return true;
                  },
                );
              },
            ),
            child: const Text('Open reminders'),
          ),
        ),
      );
      await tester.tap(find.text('Open reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.confirm));
      await tester.pumpAndSettle();
      expect(find.text(loc.alarmSettingsSavedDeviceNotUpdated), findsOneWidget);
      if (lock) active.value = false;
      await tester.tap(find.text(loc.alarmRetryDeviceUpdate));
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(deviceRetries, lock ? 0 : 1);
    });
  }

  testWidgets('locking closes the reminder form and its repeat dialog', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () => editCalendarReminderSettings(
            context: context,
            event: EventItem(id: 'trip', name: 'Trip'),
            scope: (changes: active, isCurrent: () => active.value),
            save: (_) async => fail('Locking must not save a reminder'),
          ),
          child: const Text('Open reminders'),
        ),
      ),
    );
    await tester.tap(find.text('Open reminders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.calendarRepeatSettings));
    await tester.pumpAndSettle();
    expect(find.text(loc.repeatOptionsEveryWeek), findsOneWidget);
    active.value = false;
    await tester.pumpAndSettle();
    expect(find.text(loc.alarmDialogTitle), findsNothing);
    expect(find.text(loc.repeatOptionsEveryWeek), findsNothing);
    expect(find.text('Open reminders'), findsOneWidget);
  });

  testWidgets('the account delete dialog reports rejected writes only', (
    tester,
  ) async {
    var reject = true;
    var writes = 0;
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () => runLedgerAccountDeletion(
            context,
            name: 'Personal',
            category: AccountCategory.project,
            deviceOnly: true,
            currency: 'TWD',
            scope: (changes: active, isCurrent: () => active.value),
            remove: () async {
              writes++;
              if (reject) throw StateError('rejected');
            },
          ),
          child: const Text('Delete account'),
        ),
      ),
    );
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text(loc.ledgerDeleteEntireAccount), findsOneWidget);
    expect(find.text('Personal'), findsOneWidget);
    expect(find.text(loc.accountProject), findsOneWidget);
    expect(find.text('${loc.ledgerAccountMainCurrency} · TWD'), findsOneWidget);
    expect(find.text(loc.ledgerAccountDeviceOnly), findsOneWidget);
    expect(find.text(loc.ledgerDeleteAccountImpact), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, loc.ledgerKeepAccount));
    await tester.pumpAndSettle();
    expect(writes, 0);
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, loc.delete));
    await tester.pumpAndSettle();
    expect(find.text(loc.deleteError), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    reject = false;
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, loc.delete));
    await tester.pumpAndSettle();
    expect(find.text(loc.deleteError), findsNothing);
    expect(writes, 2);
  });

  testWidgets(
    'invalid ledger scope closes only its edit or confirmation route',
    (tester) async {
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      final scope = (changes: active, isCurrent: () => active.value);
      var writes = 0;
      for (final action in ['edit', 'delete account', 'delete record']) {
        active.value = true;
        await tester.pumpWidget(
          _app(
            (context) => TextButton(
              child: Text(action),
              onPressed: () async {
                switch (action) {
                  case 'edit':
                    await showLedgerAccountIdentityEditor(
                      context,
                      name: 'Private wallet',
                      category: 'personal',
                      points: false,
                      scope: scope,
                      onSave: (_) async {
                        writes++;
                        return const EditorSaveResult();
                      },
                    );
                  case 'delete account':
                    await runLedgerAccountDeletion(
                      context,
                      name: 'Private wallet',
                      category: AccountCategory.personal,
                      deviceOnly: false,
                      scope: scope,
                      remove: () async {
                        writes++;
                      },
                    );
                  case 'delete record':
                    await runLedgerRecordDeletion(
                      context,
                      scope: scope,
                      record: expense,
                      accountName: 'Travel wallet',
                      remove: () async {
                        writes++;
                        return true;
                      },
                    );
                }
              },
            ),
          ),
        );
        final button = find.widgetWithText(TextButton, action);
        final navigator = Navigator.of(tester.element(button));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        if (action == 'delete account') {
          expect(find.text(loc.ledgerAccountDeviceOnly), findsNothing);
          expect(
            find.textContaining(loc.ledgerAccountMainCurrency),
            findsNothing,
          );
        }
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Sign-in prompt')),
          ),
        );
        await tester.pumpAndSettle();
        active.value = false;
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
        expect(find.text('Sign-in prompt'), findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
        expect(writes, 0);
      }
    },
  );

  testWidgets('delete confirmation does not return consent on cancel', (
    tester,
  ) async {
    final results = <bool>[];
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    var writes = 0;
    await tester.pumpWidget(
      _app(
        (context) => TextButton(
          onPressed: () async => results.add(
            await runLedgerRecordDeletion(
              context,
              scope: (changes: active, isCurrent: () => active.value),
              record: expense,
              accountName: 'Travel wallet',
              remove: () async {
                writes++;
                return true;
              },
            ),
          ),
          child: const Text('Open confirm'),
        ),
      ),
    );
    for (final button in [loc.cancel, loc.delete]) {
      await tester.tap(find.text('Open confirm'));
      await tester.pumpAndSettle();
      expect(find.text(loc.subscriptionDeleteRecordHint), findsOneWidget);
      expect(find.text('Train ticket'), findsOneWidget);
      expect(find.textContaining('Apr 12, 2025'), findsOneWidget);
      expect(find.textContaining('Travel wallet'), findsOneWidget);
      expect(find.text('-12.3456 USD'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
    }
    expect(results, [false, true]);
    expect(writes, 1);
  });
}
