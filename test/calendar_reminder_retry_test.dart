import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/controller_calendar_reminder_retry.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/enum.dart';

void main() {
  test('device retry only schedules an unchanged existing event', () async {
    final day = DateTime(2026, 12, 19);
    final saved = EventItem(
      id: 'event',
      account: 'owner@example.test',
      startDate: day,
      reminderOptions: [CalendarReminderOption.dayBefore8am],
    );
    var current = true;
    var rows = [saved];
    var reads = 0, syncs = 0;
    final retry = calendarDeviceReminderRetry(
      saved: saved,
      isCurrent: () => current,
      readDay: (date) async {
        expect(date, day);
        reads++;
        return rows;
      },
      sync: (event) async {
        expect(event.id, saved.id);
        syncs++;
        return true;
      },
    )!;
    expect(await retry(), isTrue);
    rows = [saved.copyWith(newReminderOptions: [])];
    expect(await retry(), isNull);
    rows = [];
    expect(await retry(), isNull);
    current = false;
    expect(await retry(), isNull);
    expect(reads, 3);
    expect(syncs, 1);
  });
}
