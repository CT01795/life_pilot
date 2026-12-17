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
  });

  final String id, description, primaryCategory;
  final DateTime? date;
  final num? value;
  final bool points;
  final String? currency;
}
