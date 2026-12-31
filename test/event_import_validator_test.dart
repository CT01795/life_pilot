import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/event/event_import_validator.dart';
import 'package:life_pilot/event/model_event_item.dart';

void main() {
  EventItem buildEvent({DateTime? startDate, DateTime? endDate}) {
    return EventItem(name: 'event', startDate: startDate, endDate: endDate);
  }

  group('EventImportValidator', () {
    test('rejects an event without a start date', () {
      expect(
        EventImportValidator.rejectionReason(
          event: buildEvent(endDate: DateTime(2026, 9, 26)),
        ),
        'missing_start_date',
      );
    });

    test('accepts a future start date and an absent end date', () {
      expect(
        EventImportValidator.rejectionReason(
          event: buildEvent(startDate: DateTime(2029, 8, 18)),
        ),
        isNull,
      );
    });

    test('accepts a valid date range', () {
      expect(
        EventImportValidator.rejectionReason(
          event: buildEvent(
            startDate: DateTime(2026, 9, 20),
            endDate: DateTime(2026, 9, 26),
          ),
        ),
        isNull,
      );
    });
  });
}
