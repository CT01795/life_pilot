import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/utils/record_row_utils.dart';

void main() {
  test('latest event row returns the newest linked detail', () {
    final latest = latestRecordRowForEvent([
      {'id': 'older', 'event_id': 'event-1', 'date': '2026-09-01T08:00:00.000'},
      {'id': 'newer', 'event_id': 'event-1', 'date': '2026-10-01T08:00:00.000'},
      {'id': 'other', 'event_id': 'event-2', 'date': '2026-10-02T08:00:00.000'},
    ], 'event-1');

    expect(latest?['id'], 'newer');
  });
}
