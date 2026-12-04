/// The selected time belongs to the next new entry, not to an edit.
class ModelLedgerEntryDate {
  ModelLedgerEntryDate({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  late DateTime _selected = _now();

  DateTime get value => _selected;
  void select(DateTime value) => _selected = value;
  void reset() => _selected = _now();

  void didSave({required bool created}) {
    if (created) reset();
  }
}
