/// Serializes opening an entry editor and snapshots its date before prefill.
final class ControllerLedgerEntryOpening {
  bool _isOpening = false;
  bool get isOpening => _isOpening;

  DateTime? begin(DateTime selectedDate) {
    if (_isOpening) return null;
    _isOpening = true;
    return selectedDate;
  }

  void finish() => _isOpening = false;
}
