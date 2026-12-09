/// Owns the active quick-entry flow for a home, independent of its buttons.
final class ControllerHomeQuickEntry {
  bool _running = false;

  /// Capture selection identity, not the version of its displayed summary.
  static bool Function() captureSelection<T>({
    required T Function() readSelection,
    required bool Function() isSessionCurrent,
  }) {
    final selection = readSelection();
    return () => isSessionCurrent() && selection == readSelection();
  }

  Future<void> run(Future<void> Function() open) async {
    if (_running) return;
    _running = true;
    try {
      await open();
    } finally {
      _running = false;
    }
  }
}
