/// One launch owns a fixed game, level and question bank through preflight.
typedef GameLaunchSelection = ({String id, int level, String bank});

class ControllerGameLaunch {
  int _selectionRevision = 0;

  void selectionChanged() => _selectionRevision++;

  bool Function() capture({
    required GameLaunchSelection selection,
    required GameLaunchSelection? Function() currentSelection,
    required bool Function() isSessionCurrent,
  }) {
    final revision = _selectionRevision;
    return () =>
        revision == _selectionRevision &&
        isSessionCurrent() &&
        currentSelection() == selection;
  }
}
