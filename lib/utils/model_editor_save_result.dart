/// Only created after a write has succeeded. Follow-ups never write the record.
enum EditorSaveIssueKind { refresh, reminder }

class EditorSaveIssue {
  const EditorSaveIssue(this.kind, {this.retry});

  final EditorSaveIssueKind kind;

  /// Null result means the original source is no longer valid.
  final Future<bool?> Function()? retry;
}

class EditorSaveResult {
  const EditorSaveResult({
    this.outsideFilter = false,
    this.issues,
    this.isCurrent,
  });

  final bool outsideFilter;
  final Future<List<EditorSaveIssue>>? issues;
  final bool Function()? isCurrent;
}

Future<EditorSaveIssue?> editorSaveReadIssue({
  required bool Function() isCurrent,
  required Future<bool> Function() read,
}) async {
  Future<bool?> retry() async {
    if (!isCurrent()) return null;
    bool succeeded;
    try {
      succeeded = await read();
    } catch (_) {
      succeeded = false;
    }
    return isCurrent() ? succeeded : null;
  }

  return await retry() == false
      ? EditorSaveIssue(EditorSaveIssueKind.refresh, retry: retry)
      : null;
}
