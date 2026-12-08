import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar.dart';

void main() {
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
