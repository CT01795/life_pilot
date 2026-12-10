/// Owns the active quick-entry flow for a home, independent of its buttons.
final class ControllerHomeQuickEntry {
  bool _running = false;
  final _selections = <bool, Object>{};
  final _revisions = <bool, int>{};

  bool switchingLedger({required bool points}) =>
      _selections.containsKey(points);
  int selectionRevision({required bool points}) => _revisions[points] ?? 0;

  void resetSelections() {
    _selections.clear();
    for (final points in [false, true]) {
      _revisions[points] = selectionRevision(points: points) + 1;
    }
  }

  Future<void> runSelection({
    required bool points,
    required void Function() onChanged,
    required Future<void> Function() save,
  }) async {
    if (switchingLedger(points: points)) return;
    final token = _selections[points] = Object();
    _revisions[points] = selectionRevision(points: points) + 1;
    try {
      onChanged();
      await save();
    } finally {
      if (identical(_selections[points], token)) {
        _selections.remove(points);
        onChanged();
      }
    }
  }

  Future<void> runForLedger({
    required bool points,
    required Future<void> Function() open,
  }) => switchingLedger(points: points) ? Future<void>.value() : _run(open);

  /// Capture selection identity, not the version of its displayed summary.
  static bool Function() captureSelection<T>({
    required T Function() readSelection,
    required bool Function() isSessionCurrent,
  }) {
    final selection = readSelection();
    return () => isSessionCurrent() && selection == readSelection();
  }

  Future<void> _run(Future<void> Function() open) async {
    if (_running) return;
    _running = true;
    try {
      await open();
    } finally {
      _running = false;
    }
  }
}
