/// Only one detail can be opened from the same overview at a time.
final class ControllerLedgerOverviewOpening {
  bool _opening = false;

  Future<void> run({
    required bool Function() isCurrent,
    required Future<void> Function() open,
  }) async {
    if (_opening || !isCurrent()) return;
    _opening = true;
    try {
      await open();
    } finally {
      _opening = false;
    }
  }
}
