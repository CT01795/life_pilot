import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/event_date_range.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_schedule_cards.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';

void main() {
  final loc = lookupAppLocalizations(const Locale('en'));

  test('an earlier end on the same date keeps the existing alignment rule', () {
    final day = DateTime(2026, 12, 9);
    const start = TimeOfDay(hour: 11, minute: 0);
    const earlier = TimeOfDay(hour: 9, minute: 30);
    final sameDay = eventDraftTimeChange(
      startDate: day,
      endDate: day,
      startTime: start,
      endTime: null,
      picked: earlier,
      isStart: false,
    );
    expect(sameDay, (start: start, end: start, adjustedEndFrom: earlier));
    final nextDay = eventDraftTimeChange(
      startDate: day,
      endDate: DateTime(2026, 12, 10),
      startTime: start,
      endTime: null,
      picked: earlier,
      isStart: false,
    );
    expect(nextDay, (start: start, end: earlier, adjustedEndFrom: null));
  });

  for (final memory in [false, true]) {
    testWidgets(
      'shared date cards keep the draft until save (memory=$memory)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final event = EventItem(
          id: 'schedule',
          name: 'Trip',
          startDate: DateTime(2026, 12, 9),
          endDate: DateTime(2026, 12, 8),
          startTime: const TimeOfDay(hour: 11, minute: 0),
        );
        final writes = <EventItem>[];
        var reads = 0;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<EventItem>(
                  MaterialPageRoute(
                    builder: (_) => memory
                        ? PageMemoryAdd.offline(
                            offlineOwner: 'local@example.test',
                            existingEvent: event,
                            showSavedFeedback: false,
                            saveOffline: (row, {required isNew}) async {
                              writes.add(row);
                            },
                          )
                        : PageCalendarAdd.offline(
                            offlineAccount: 'local@example.test',
                            existingEvent: event,
                            loadOfflineEventsOfDay: (_) async {
                              reads++;
                              return [];
                            },
                            saveOffline: (row, {required isNew}) async {
                              writes.add(row);
                              return const EditorSaveResult();
                            },
                          ),
                  ),
                ),
                child: const Text('Open schedule'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open schedule'));
        await tester.pumpAndSettle();
        final schedule = find.byType(EventScheduleCards);
        expect(schedule, findsOneWidget);
        final start = find.text(loc.startDate);
        final end = find.text(loc.endDate);
        expect(
          tester.getTopLeft(start).dy,
          lessThan(tester.getTopLeft(end).dy),
        );
        expect(find.text(loc.eventScheduleTimeUnset), findsOneWidget);
        expect(find.text(loc.invalidEventDateRange), findsOneWidget);

        await tester.tap(find.widgetWithText(FilledButton, loc.save));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(writes, isEmpty);
        expect(reads, 0);

        await tester.ensureVisible(end);
        await tester.tap(end);
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<DatePickerDialog>(find.byType(DatePickerDialog))
              .initialDate,
          DateTime(2026, 12, 8),
        );
        await tester.tap(find.text('Cancel').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text(loc.invalidEventDateRange), findsOneWidget);

        await tester.tap(end);
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(DatePickerDialog),
                matching: find.text('10'),
              )
              .hitTestable(),
        );
        await tester.tap(find.text('OK').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text(loc.invalidEventDateRange), findsNothing);
        expect(find.text(loc.eventScheduleCrossDay), findsOneWidget);
        expect(event.endDate, DateTime(2026, 12, 8));
        expect(writes, isEmpty);
        expect(reads, 0);
        await tester.tap(find.widgetWithText(FilledButton, loc.save));
        await tester.pumpAndSettle();
        expect(writes.single.endDate, DateTime(2026, 12, 10));
        expect(writes.single.endTime, isNull);
        expect(reads, memory ? 0 : 1);
      },
    );
    testWidgets(
      'save reveals an invalid collapsed sub-event (memory=$memory)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 680));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final event = EventItem(
          id: 'root',
          name: 'Trip',
          startDate: DateTime(2026, 12, 9),
          subEvents: [
            EventItem(
              id: 'invalid-child',
              name: 'Stop',
              startDate: DateTime(2026, 12, 9),
              endDate: DateTime(2026, 12, 8),
            ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: memory
                ? PageMemoryAdd.offline(
                    offlineOwner: 'local@example.test',
                    existingEvent: event,
                    saveOffline: (_, {required isNew}) async =>
                        fail('Invalid dates must not save'),
                  )
                : PageCalendarAdd.offline(
                    offlineAccount: 'local@example.test',
                    existingEvent: event,
                    loadOfflineEventsOfDay: (_) async =>
                        fail('Invalid dates must not query'),
                    saveOffline: (_, {required isNew}) async =>
                        fail('Invalid dates must not save'),
                  ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(loc.invalidEventDateRange), findsNothing);
        await tester.tap(find.widgetWithText(FilledButton, loc.save));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text(loc.invalidEventDateRange), findsOneWidget);
        expect(
          find.text(loc.invalidEventDateRange).hitTestable(),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('wide cards split by endpoint and time picker closes on lock', (
    tester,
  ) async {
    final active = ValueNotifier(true);
    addTearDown(active.dispose);
    var applied = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: EventScheduleCards(
            startDate: DateTime(2026, 12, 9),
            endDate: DateTime(2026, 12, 10),
            startTime: const TimeOfDay(hour: 11, minute: 0),
            endTime: const TimeOfDay(hour: 7, minute: 45),
            invalidDateRange: false,
            captureScope: () =>
                (changes: active, isCurrent: () => active.value),
            onDateChanged: (_, {required isStart}) => applied = true,
            onTimeChanged: (_, {required isStart}) {
              applied = true;
              return null;
            },
          ),
        ),
      ),
    );
    final start = tester.getTopLeft(find.text(loc.startDate));
    final end = tester.getTopLeft(find.text(loc.endDate));
    expect(start.dy, end.dy);
    expect(start.dx, lessThan(end.dx));
    await tester.tap(find.text(loc.endTime));
    await tester.pumpAndSettle();
    final picker = find.byType(TimePickerDialog);
    expect(
      tester.widget<TimePickerDialog>(picker).initialTime,
      const TimeOfDay(hour: 7, minute: 45),
    );
    active.value = false;
    await tester.pumpAndSettle();
    expect(picker, findsNothing);
    expect(applied, isFalse);
  });
}
