/// Separates a successful account write from permission to move the list.
final class ControllerLedgerAccountBrowse {
  int _revision = 0;

  void changed() => _revision++;

  bool Function() capture() {
    final revision = _revision;
    return () => _revision == revision;
  }
}
