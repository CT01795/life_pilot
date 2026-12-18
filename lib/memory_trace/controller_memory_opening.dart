/// Keeps one memory flow open from its initial read until its route returns.
final class ControllerMemoryOpening {
  bool Function()? _active;

  Future<void> run({
    required bool Function() isCurrent,
    required Future<void> Function() open,
  }) async {
    if (!isCurrent() || _active?.call() == true) return;
    _active = isCurrent;
    try {
      await open();
    } finally {
      if (identical(_active, isCurrent)) _active = null;
    }
  }
}
