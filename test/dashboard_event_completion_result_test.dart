import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_feedback.dart';

void main() {
  test(
    'partial writes are reported separately and are never retried',
    () async {
      final writes = <String>[];
      final result = await const ControllerDashboardEventCompletion().complete(
        isCurrent: () => true,
        completeSchedule: () async {
          writes.add('schedule');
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
                const ModelEventCompletionResult(
                  memorySaved: true,
                  incomeSaved: false,
                  expenseSaved: false,
                  pointsSaved: true,
                  unconfirmed: {
                    EventCompletionItem.income,
                    EventCompletionItem.expense,
                  },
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
