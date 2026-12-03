import 'package:life_pilot/utils/value_parser.dart';

typedef RecordRow = Map<String, dynamic>;

const String reservedRecordCategory = 'reserved';

int compareRecordDatesNewestFirst(DateTime? a, DateTime? b) =>
    a == null ? (b == null ? 0 : 1) : (b == null ? -1 : b.compareTo(a));

int compareRecordRowsNewestFirst(RecordRow a, RecordRow b) =>
    compareRecordDatesNewestFirst(
      tryParseDateTimeValue(a['date']),
      tryParseDateTimeValue(b['date']),
    );

bool isReservedRecordRow(RecordRow row) =>
    row['primary_category'] == reservedRecordCategory;

RecordRow? latestRecordRowWhere(
  Iterable<RecordRow> rows,
  bool Function(RecordRow row) matches,
) {
  RecordRow? latest;
  for (final row in rows) {
    if (!matches(row)) continue;
    if (latest == null || compareRecordRowsNewestFirst(row, latest) < 0) {
      latest = row;
    }
  }
  return latest;
}

RecordRow? latestRecordRowForEvent(Iterable<RecordRow> rows, String eventId) =>
    latestRecordRowWhere(
      rows,
      (row) => parseStringValue(row['event_id']) == eventId,
    );
