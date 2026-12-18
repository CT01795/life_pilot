import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_feedback.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_sheet.dart';

void main() {
  testWidgets('a late reminder retry cannot replace the next notification', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final result = Completer<bool>();
    final messenger = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: messenger,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEventCompletionFeedback(
                context,
                ModelEventCompletionResult(
                  memorySaved: false,
                  incomeSaved: false,
                  expenseSaved: false,
                  pointsSaved: false,
                  retryReminder: () => result.future,
                ),
              ),
              child: const Text('Complete first'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Complete first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    messenger.currentState!
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Next notification')));
    await tester.pumpAndSettle();
    expect(find.text('Next notification'), findsOneWidget);

    result.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Next notification'), findsOneWidget);
    expect(find.textContaining(loc.cancelAlarm), findsNothing);
  });

  test(
    'reminder retry only cancels the reminder and cannot run out of scope',
    () async {
      var active = true;
      var schedules = 0;
      var records = 0;
      var cancellations = 0;
      final result = await const ControllerDashboardEventCompletion().complete(
        isCurrent: () => active,
        completeSchedule: () async {
          schedules++;
          return CalendarCompletionStatus.completedNow;
        },
        cancelReminder: () async => ++cancellations == 3,
        writes: [
          (
            items: {EventCompletionItem.points},
            save: () async {
              records++;
            },
          ),
        ],
      );
      final retry = result!.retryReminder!;
      expect(await retry(), isFalse);
      expect(await retry(), isTrue);
      expect(await retry(), isTrue);
      active = false;
      expect(await retry(), isFalse);
      expect((schedules, records, cancellations), (1, 1, 3));
    },
  );

  test(
    'a changed ledger skips its write after schedule confirmation',
    () async {
      var accountingCurrent = true;
      var savedPoints = false;
      final result = await const ControllerDashboardEventCompletion().complete(
        isCurrent: () => true,
        completeSchedule: () async {
          accountingCurrent = false;
          return CalendarCompletionStatus.completedNow;
        },
        cancelReminder: () async => true,
        canWrite: (items) =>
            !items.contains(EventCompletionItem.expense) || accountingCurrent,
        writes: [
          (
            items: {EventCompletionItem.expense},
            save: () async => fail('must not submit against the old account'),
          ),
          (
            items: {EventCompletionItem.points},
            save: () async {
              savedPoints = true;
            },
          ),
        ],
      );
      expect(result?.scheduleSaved, isTrue);
      expect(result?.linkedAccountChanged, isTrue);
      expect(result?.unconfirmed, isEmpty);
      expect(savedPoints, isTrue);
    },
  );

  test('existing memory is confirmed without a new write or retry', () async {
    final result = await const ControllerDashboardEventCompletion().complete(
      isCurrent: () => true,
      completeSchedule: () async => CalendarCompletionStatus.completedNow,
      cancelReminder: () async => true,
      saveMemoryIfAbsent: () async => false,
      writes: [],
    );
    expect(result!.scheduleSaved, isTrue);
    expect(result.memorySaved, isFalse);
    expect(result.memoryAlreadyExists, isTrue);
    expect(result.unconfirmed, isEmpty);
  });
  testWidgets('only adding a memory still lets the user choose the day', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEventCompletionSheet(
                context,
                eventName: 'Overnight event',
                accountingCurrency: 'TWD',
                allowPoints: false,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text(loc.recordDate), findsNothing);
    await tester.tap(find.text(loc.memoryAdd));
    await tester.pumpAndSettle();
    expect(find.text(loc.recordDate), findsOneWidget);
    expect(find.text(loc.recordTime), findsNothing);
  });
  test(
    'partial writes are reported separately and are never retried',
    () async {
      final writes = <String>[];
      final result = await const ControllerDashboardEventCompletion().complete(
        isCurrent: () => true,
        completeSchedule: () async {
          writes.add('schedule');
          return CalendarCompletionStatus.completedNow;
        },
        cancelReminder: () async {
          throw StateError('reminder failed');
        },
        writes: [
          (
            items: {EventCompletionItem.memory},
            save: () async {
              writes.add('memory');
            },
          ),
          (
            items: {EventCompletionItem.income, EventCompletionItem.expense},
            save: () async {
              writes.add('accounting');
              throw StateError('response unavailable');
            },
          ),
          (
            items: {EventCompletionItem.points},
            save: () async {
              writes.add('points');
            },
          ),
        ],
      );
      expect(writes, ['schedule', 'memory', 'accounting', 'points']);
      expect(result?.scheduleSaved, isTrue);
      expect(result?.retryReminder, isNotNull);
      expect(result?.memorySaved, isTrue);
      expect(result?.pointsSaved, isTrue);
      expect(result?.incomeSaved, isFalse);
      expect(result?.expenseSaved, isFalse);
      expect(result?.unconfirmed, {
        EventCompletionItem.income,
        EventCompletionItem.expense,
      });
    },
  );

  test('unconfirmed schedule does not start optional writes', () async {
    var writes = 0;
    final result = await const ControllerDashboardEventCompletion().complete(
      isCurrent: () => true,
      completeSchedule: () async {
        throw StateError('schedule failed');
      },
      cancelReminder: () async {
        writes++;
        return true;
      },
      writes: [
        (
          items: {EventCompletionItem.points},
          save: () async {
            writes++;
          },
        ),
      ],
    );
    expect(result?.scheduleSaved, isFalse);
    expect(writes, 0);
  });

  for (final status in [
    CalendarCompletionStatus.notFound,
    CalendarCompletionStatus.alreadyCompleted,
  ]) {
    test('$status does not start reminder or optional writes', () async {
      var writes = 0;
      final result = await const ControllerDashboardEventCompletion().complete(
        isCurrent: () => true,
        completeSchedule: () async => status,
        cancelReminder: () async {
          writes++;
          return false;
        },
        saveMemoryIfAbsent: () async {
          writes++;
          return true;
        },
        writes: [
          (
            items: {EventCompletionItem.points},
            save: () async {
              writes++;
            },
          ),
        ],
      );
      expect(result?.skippedStatus, status);
      expect(result?.scheduleSaved, isFalse);
      expect(writes, 0);
    });
  }

  testWidgets('partial result presents only the affected module for review', (
    tester,
  ) async {
    final loc = lookupAppLocalizations(const Locale('en'));
    final reviewed = <EventCompletionItem>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showEventCompletionFeedback(
                context,
                ModelEventCompletionResult(
                  memorySaved: true,
                  incomeSaved: false,
                  expenseSaved: false,
                  pointsSaved: true,
                  unconfirmed: const {
                    EventCompletionItem.income,
                    EventCompletionItem.expense,
                  },
                  retryReminder: () async => false,
                ),
                onReview: reviewed.add,
              ),
              child: const Text('Show completion'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show completion'));
    await tester.pumpAndSettle();
    expect(find.textContaining(loc.eventMemory), findsOneWidget);
    expect(find.widgetWithText(TextButton, loc.retry), findsOneWidget);
    expect(
      find.textContaining(loc.calendarCompletionReminderNotUpdated),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        loc.eventCompletionUnconfirmed(
          '${loc.eventIncome} · ${loc.eventExpense}',
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(SnackBarAction, loc.review));
    await tester.pumpAndSettle();
    expect(find.text(loc.eventCompletionCheckBeforeAdding), findsOneWidget);
    expect(
      find.widgetWithText(SimpleDialogOption, loc.memoryTrace),
      findsNothing,
    );
    expect(
      find.widgetWithText(SimpleDialogOption, loc.pointsRecord),
      findsNothing,
    );
    await tester.tap(
      find.widgetWithText(SimpleDialogOption, loc.accountRecords),
    );
    await tester.pumpAndSettle();
    expect(reviewed, [EventCompletionItem.income]);
  });
}
