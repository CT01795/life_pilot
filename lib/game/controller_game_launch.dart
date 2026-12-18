class ControllerGameLaunch {
  int _selectionRevision = 0;
  bool _questionsOpen = false;

  Future<void> runQuestionNavigation(Future<void> Function() open) async {
    if (_questionsOpen) return;
    _questionsOpen = true;
    try {
      await open();
    } finally {
      _questionsOpen = false;
    }
  }

  void selectionChanged() => _selectionRevision++;

  /// One launch owns a fixed selection through preflight.
  bool Function() capture<T>({
    required T selection,
    required T? Function() currentSelection,
    required bool Function() isSessionCurrent,
  }) {
    final revision = _selectionRevision;
    return () =>
        revision == _selectionRevision &&
        isSessionCurrent() &&
        currentSelection() == selection;
  }
}
