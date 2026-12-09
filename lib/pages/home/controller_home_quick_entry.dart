/// Owns the active quick-entry flow for a home, independent of its buttons.
final class ControllerHomeQuickEntry {
  bool _running = false;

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
