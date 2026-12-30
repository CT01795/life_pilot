typedef LedgerRecordEditorInput = ({
  bool positive,
  String value,
  String description,
  DateTime date,
  String category,
  String secondary,
  String? currency,
});

/// Compares the unsaved inputs without building a persisted record or running
/// submit validation. A draft can still be dirty when its amount is invalid.
final class ControllerLedgerRecordDraft {
  ControllerLedgerRecordDraft(LedgerRecordEditorInput initial)
    : _initial = _comparable(initial);

  final LedgerRecordEditorInput _initial;

  bool hasChanges(LedgerRecordEditorInput current) =>
      _initial != _comparable(current);

  static LedgerRecordEditorInput _comparable(LedgerRecordEditorInput input) => (
    positive: input.positive,
    value: input.value.trim(),
    description: input.description.trim(),
    date: input.date.toUtc(),
    category: input.category,
    secondary: input.secondary.trim(),
    currency: input.currency,
  );
}
