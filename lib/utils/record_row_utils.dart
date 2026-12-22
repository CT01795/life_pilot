import 'package:life_pilot/utils/value_parser.dart';

typedef RecordRow = Map<String, dynamic>;

const String reservedRecordCategory = 'reserved';

int compareRecordDatesNewestFirst(DateTime? a, DateTime? b) =>
    a == null ? (b == null ? 0 : 1) : (b == null ? -1 : b.compareTo(a));

int _compareRecordRowsNewestFirst(RecordRow a, RecordRow b) =>
    compareRecordDatesNewestFirst(
      tryParseDateTimeValue(a['date']),
      tryParseDateTimeValue(b['date']),
    );

bool isReservedRecordRow(RecordRow row) =>
    row['primary_category'] == reservedRecordCategory;

/// Mirrors the cloud lookup: full record date descending, then ID descending.
List<String> rankLinkedLedgerAccountIds(Iterable<RecordRow> rows) {
  final ordered = rows.toList()
    ..sort((a, b) {
      final byDate = _compareRecordRowsNewestFirst(a, b);
      return byDate != 0
          ? byDate
          : parseStringValue(b['id']).compareTo(parseStringValue(a['id']));
    });
  return {
    for (final row in ordered) ?parseOptionalStringValue(row['account_id']),
  }.toList(growable: false);
}

RecordRow? latestRecordRowWhere(
  Iterable<RecordRow> rows,
  bool Function(RecordRow row) matches,
) {
  RecordRow? latest;
  for (final row in rows) {
    if (!matches(row)) continue;
    if (latest == null || _compareRecordRowsNewestFirst(row, latest) < 0) {
      latest = row;
    }
  }
  return latest;
}
