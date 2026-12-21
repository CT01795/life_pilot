import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar.dart';
import 'package:life_pilot/event/model_event_item.dart';

void main() {
  test('deleting from a cached month refreshes the grid and day list', () {
    final model = ModelCalendar();
    final october = DateTime(2026, 10);
    final november = DateTime(2026, 11);
    // Different owners can have the same event ID in a shared month.
    final kept = EventItem(
      id: 'same-id',
      account: 'viewer@example.test',
      startDate: october,
    );
    final removed = EventItem(
      id: 'same-id',
      account: 'owner@example.test',
      startDate: october,
      endDate: november,
    );
    model.cacheMonthEvents(october, [kept, removed]);
    model.cacheMonthEvents(november, [removed]);

    List<EventItem> firstWeek(DateTime month) =>
        model.eventRowsForWeek(month, 0).map((row) => row.event).toList();

    expect(firstWeek(october), unorderedEquals([kept, removed]));
    expect(firstWeek(november), [removed]);

    model.removeEvent(removed);

    expect(model.monthSnapshot(october), [kept]);
    expect(model.monthSnapshot(november), isEmpty);
    expect(model.monthSnapshot(DateTime(2026, 12)), isNull);
    expect(() => model.monthSnapshot(october)!.clear(), throwsUnsupportedError);
    expect(firstWeek(october), [kept]);
    expect(firstWeek(november), isEmpty);
    expect(model.cachedEventsOfDay(october), [kept]);
    expect(model.cachedEventsOfDay(november), isEmpty);
  });

  test('invalidating an event clears affected and adjacent month caches', () {
    final model = ModelCalendar();
    for (var month = 8; month <= 11; month++) {
      model.cacheMonthEvents(DateTime(2026, month), []);
    }

    model.invalidateEventRange(startDate: DateTime(2026, 9, 15));

    expect(model.hasMonthSnapshot('2026-11'), isTrue);
    expect(model.hasMonthSnapshot('2026-08'), isFalse);
    expect(model.hasMonthSnapshot('2026-10'), isFalse);
    expect(model.cachedEventsOfDay(DateTime(2026, 9, 15)), isNull);
    expect(model.cachedEventsOfDay(DateTime(2026, 11, 15)), isEmpty);
  });

  test(
    'invalidating a range clears every spanned month and grid neighbour',
    () {
      final model = ModelCalendar();
      for (var month = 7; month <= 13; month++) {
        model.cacheMonthEvents(DateTime(2026, month), []);
      }

      model.invalidateEventRange(
        startDate: DateTime(2026, 8, 31),
        endDate: DateTime(2026, 11, 1),
      );

      expect(model.hasMonthSnapshot('2027-01'), isTrue);
      expect(model.hasMonthSnapshot('2026-07'), isFalse);
      expect(model.hasMonthSnapshot('2026-12'), isFalse);
      expect(model.cachedEventsOfDay(DateTime(2026, 11, 15)), isNull);
      expect(model.cachedEventsOfDay(DateTime(2027, 1, 15)), isEmpty);
    },
  );
}
