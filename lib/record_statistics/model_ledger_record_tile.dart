import 'package:life_pilot/utils/record_row_utils.dart';

typedef LedgerRecordDayGroup = ({DateTime? day, bool reserved});

/// Group adjacent rows without reordering the reserved-first result window.
LedgerRecordDayGroup ledgerRecordDayGroup(DateTime? date, String category) {
  final local = date?.toLocal();
  return (
    day: local == null ? null : DateTime(local.year, local.month, local.day),
    reserved: category == reservedRecordCategory,
  );
}

/// Data the ledger tile displays, independent of persistence and actions.
class LedgerRecordTileData {
  const LedgerRecordTileData({
    required this.id,
    required this.description,
    required this.date,
    required this.primaryCategory,
    required this.value,
    required this.points,
    this.currency,
    this.secondaryCategory,
  });

  final String id, description, primaryCategory;
  final DateTime? date;
  final num? value;
  final bool points;
  final String? currency;
  final String? secondaryCategory;

  LedgerRecordDayGroup get dayGroup =>
      ledgerRecordDayGroup(date, primaryCategory);
}
