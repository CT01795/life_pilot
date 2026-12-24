import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/widgets_calendar_memory_flow.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_event_ui.dart' as event_ui;
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/l10n/app_localizations_en.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';

class _PendingActions {
  int deletes = 0;
  final deleted = Completer<void>();
  final duplicate = Completer<bool>();
  Future<void> persistDeletion() {
    deletes++;
    return deleted.future;
  }

  Future<bool> handleEventCheckboxIsAlreadyAdd(EventItem event) =>
      duplicate.future;
  bool canDelete({required String account, bool isApproved = false}) => true;
  String get fromTableName => TableNames.recommendEvents;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Calendar extends _PendingActions implements ControllerCalendar {
  @override
  Future<EventDeletionResult> deleteEvent(EventItem event) async {
    await persistDeletion();
    return const EventDeletionResult();
  }

  @override
  Future<Set<String>> calendarMemoryIds(Set<String> ids) async =>
      await duplicate.future ? ids : {};
}

class _Events extends _PendingActions implements ControllerEvent {
  @override
  bool Function() captureDataScope() =>
      () => true;

  @override
  Future<EventDeletionResult> deleteEvent(EventItem event) async {
    await persistDeletion();
    return const EventDeletionResult();
  }
}

void main() {
  final loc = AppLocalizationsEn();
  final event = EventItem(id: 'a', name: 'Event');
  testWidgets(
    'confirmed deletion reports reminder failure and retries only the reminder',
    (tester) async {
      var deletes = 0;
      var cancellations = 0;
      final active = ValueNotifier(true);
      addTearDown(active.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                child: const Text('Remove calendar event'),
                onPressed: () => runEventDeletionWithResult(
                  context,
                  name: event.name,
                  date: DateTime(2025, 4, 12),
                  endDate: DateTime(2025, 4, 13),
                  scope: (changes: active, isCurrent: () => active.value),
                  remove: () async {
                    deletes++;
                    return ControllerNotification.afterReminderCancellation(
                      () async => ++cancellations > 1,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Remove calendar event'));
      await tester.pumpAndSettle();
      expect(find.text(event.name), findsOneWidget);
      expect(
        find.textContaining('Apr 12, 2025 – Apr 13, 2025'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, loc.delete));
      await tester.pumpAndSettle();
      expect(find.textContaining(loc.deleteOk), findsOneWidget);
      expect(
        find.textContaining(loc.dataCleanupRemindersFailed),
        findsOneWidget,
      );
      await tester.tap(find.text(loc.retry));
      await tester.pumpAndSettle();
      expect(find.text(loc.deleteOk), findsOneWidget);
      expect(find.textContaining(loc.dataCleanupRemindersFailed), findsNothing);
      expect(deletes, 1);
      expect(cancellations, 2);
    },
  );

  for (final calendar in [true, false]) {
    group(calendar ? 'calendar UI' : 'event/memory UI', () {
      late _PendingActions actions;
      late Future<void> Function(BuildContext) delete;
      late Future<void> Function(BuildContext) transfer;
      late BuildContext source;
      late StateSetter rebuild;
      late bool visible;
      late ValueNotifier<bool> active;
      Future<void> mount(WidgetTester tester) async {
        visible = true;
        active = ValueNotifier(true);
        addTearDown(active.dispose);
        final scope = (changes: active, isCurrent: () => active.value);
        if (calendar) {
          final controller = _Calendar();
          actions = controller;
          delete = (context) => runEventDeletionWithResult(
            context,
            name: event.name,
            scope: scope,
            remove: () => controller.deleteEvent(event),
          );
          transfer = (context) => runCalendarMemorySave(
            context,
            eventName: event.name,
            scope: scope,
            readExisting: () async => (await controller.calendarMemoryIds({
              event.id,
            })).contains(event.id),
            save: (_) async => fail('must not save from a dismissed dialog'),
          );
        } else {
          final controller = _Events();
          actions = controller;
          delete = (context) => event_ui.onDeletePressed(
            context: context,
            controller: controller,
            event: event,
            scope: scope,
          );
          transfer = (context) => event_ui.onMemoryCheckboxChanged(
            context: context,
            controller: controller,
            value: true,
            event: event,
            loc: loc,
          );
        }
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            navigatorKey: navigatorKey,
            scaffoldMessengerKey: scaffoldMessengerKey,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return visible
                      ? Builder(
                          builder: (context) {
                            source = context;
                            return const Text('Source');
                          },
                        )
                      : const Text('Replacement');
                },
              ),
            ),
          ),
        );
      }

      Future<void> removeSource(WidgetTester tester) async {
        rebuild(() => visible = false);
        await tester.pump();
        expect(source.mounted, isFalse);
      }

      testWidgets('confirmation after source removal cannot start deletion', (
        tester,
      ) async {
        await mount(tester);
        final operation = delete(source);
        await tester.pumpAndSettle();
        await removeSource(tester);
        await tester.tap(find.text(loc.delete));
        await tester.pumpAndSettle();
        await operation;
        expect(actions.deletes, 0);
        expect(tester.takeException(), isNull);
      });
      testWidgets('scope change closes only the delete confirmation', (
        tester,
      ) async {
        await mount(tester);
        final operation = delete(source);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        final navigator = Navigator.of(source);
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Sign in')),
          ),
        );
        await tester.pumpAndSettle();
        active.value = false;
        await tester.pumpAndSettle();
        await operation;
        expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
        expect(find.text('Sign in'), findsOneWidget);
        expect(actions.deletes, 0);
      });
      for (final fails in [false, true]) {
        testWidgets(
          'late deletion result ignores removed source (failure: $fails)',
          (tester) async {
            await mount(tester);
            final operation = delete(source);
            await tester.pumpAndSettle();
            await tester.tap(find.text(loc.delete));
            await tester.pumpAndSettle();
            expect(actions.deletes, 1);
            await removeSource(tester);
            if (fails) {
              actions.deleted.completeError(StateError('offline'));
            } else {
              actions.deleted.complete();
            }
            await operation;
            await tester.pumpAndSettle();
            expect(find.text('Replacement'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
      testWidgets('late duplicate check cannot open a transfer dialog', (
        tester,
      ) async {
        await mount(tester);
        final operation = transfer(source);
        await removeSource(tester);
        actions.duplicate.complete(false);
        await operation;
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      });
      if (calendar) {
        testWidgets('scope change closes the overwrite dialog below sign-in', (
          tester,
        ) async {
          await mount(tester);
          final operation = transfer(source);
          actions.duplicate.complete(true);
          await tester.pumpAndSettle();
          expect(find.text(loc.memoryAddError), findsOneWidget);
          Navigator.of(source).push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Sign in')),
            ),
          );
          await tester.pumpAndSettle();
          active.value = false;
          await tester.pumpAndSettle();
          await operation;
          expect(find.byType(AlertDialog, skipOffstage: false), findsNothing);
          expect(find.text('Sign in'), findsOneWidget);
        });

        testWidgets('cancel overwrite leaves the existing memory selected', (
          tester,
        ) async {
          await mount(tester);
          var writes = 0;
          final operation = runCalendarMemorySave(
            source,
            eventName: event.name,
            scope: (changes: active, isCurrent: () => active.value),
            readExisting: () async => true,
            save: (_) async {
              writes++;
              return true;
            },
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(loc.cancel));
          await tester.pumpAndSettle();
          expect(await operation, isTrue);
          expect(writes, 0);
        });
      }
    });
  }
}
