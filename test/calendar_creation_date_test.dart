import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/calendar/model_calendar_creation_date.dart';

void main() {
  test('calendar creation uses today only in the same month and year', () {
    final today = DateTime(2026, 12, 7, 10);
    expect(calendarCreationDate(DateTime(2026, 12), today), today);
    expect(
      calendarCreationDate(DateTime(2025, 12, 15), today),
      DateTime(2025, 12),
    );
    expect(calendarCreationDate(DateTime(2027, 1), today), DateTime(2027, 1));
  });
}
