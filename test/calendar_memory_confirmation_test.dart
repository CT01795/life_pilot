import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/widgets_calendar_memory_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));
  final day = DateTime(2025, 4, 12);
  final event = EventItem(
    id: 'trip',
    name: 'Museum visit',
    startDate: day,
    endDate: day,
    startTime: const TimeOfDay(hour: 10, minute: 30),
    endTime: const TimeOfDay(hour: 12, minute: 15),
  );

  for (final (exists, retry, lock) in [
    (false, false, false),
    (true, false, false),
    (true, true, false),
    (true, true, true),
  ]) {
    testWidgets(
      'add to memories (existing=$exists, retry=$retry, lock=$lock)',
      (tester) async {
        final active = ValueNotifier(true);
        addTearDown(active.dispose);
        var reads = 0;
        final writes = <bool>[];
        bool? selected;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    selected = await runCalendarMemorySave(
                      context,
                      event: event,
                      scope: (changes: active, isCurrent: () => active.value),
                      readExisting: () async {
                        reads++;
                        if (retry && reads == 1) {
                          throw StateError('Unavailable');
                        }
                        return exists;
                      },
                      save: (replace) async {
                        writes.add(replace);
                        return true;
                      },
                    );
                  },
                  child: const Text('Add this trip'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Add this trip'));
        await tester.pumpAndSettle();
        expect(reads, 1);
        expect(writes, isEmpty);
        final create = find.widgetWithText(
          FilledButton,
          loc.calendarMemoryCreateAction,
        );
        final overwrite = find.widgetWithText(
          FilledButton,
          loc.calendarMemoryOverwriteAction,
        );
        if (retry) {
          expect(find.text(loc.calendarMemoryLookupFailed), findsOneWidget);
          expect(create, findsNothing);
          expect(overwrite, findsNothing);
          if (lock) {
            active.value = false;
            await tester.pumpAndSettle();
            expect(find.byType(AlertDialog), findsNothing);
            expect(reads, 1);
            expect(writes, isEmpty);
            expect(selected, isFalse);
            return;
          }
          await tester.tap(find.text(loc.retry));
          await tester.pumpAndSettle();
          expect(reads, 2);
          expect(writes, isEmpty);
        }
        expect(find.text(event.name), findsOneWidget);
        expect(find.textContaining('Apr 12, 2025'), findsOneWidget);
        expect(find.textContaining('10:30'), findsOneWidget);
        expect(find.textContaining('12:15'), findsOneWidget);
        expect(find.text(loc.calendarMemorySourceUnchanged), findsOneWidget);
        expect(create, exists ? findsNothing : findsOneWidget);
        expect(overwrite, exists ? findsOneWidget : findsNothing);
        expect(
          find.text(loc.calendarMemoryOverwriteDetails),
          exists ? findsOneWidget : findsNothing,
        );
        await tester.tap(exists ? overwrite : create);
        await tester.pumpAndSettle();
        expect(selected, isTrue);
        expect(writes, [exists]);
        expect(reads, retry ? 2 : 1);
        expect(
          find.text(exists ? loc.calendarMemoryUpdated : loc.memoryAddOk),
          findsOneWidget,
        );
        expect(event.isCompleted, isFalse);
      },
    );
  }
}
