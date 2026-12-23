import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';

/// Keeps each retry tied to its own feedback and drops stale source actions.
Future<void> showEditorSaveFeedback(
  BuildContext context,
  EditorSaveResult result, {
  required bool Function() isCurrent,
}) async {
  if (!context.mounted || !isCurrent()) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final loc = AppLocalizations.of(context)!;
  final issues = await result.issues ?? const [];
  bool current() =>
      messenger.mounted && isCurrent() && result.isCurrent?.call() != false;

  void show(List<EditorSaveIssue> pending) {
    if (!current()) return;
    final hasRetry = pending.any((issue) => issue.retry != null);
    final message = [
      result.outsideFilter ? loc.editorSavedOutsideFilter : loc.editorSaved,
      if (pending.any((issue) => issue.kind == EditorSaveIssueKind.refresh))
        loc.editorSavedRefreshFailed,
      if (pending.any((issue) => issue.kind == EditorSaveIssueKind.reminder))
        loc.alarmSettingsSavedDeviceNotUpdated,
    ].join('\n');
    bool retrying = false;
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action: !hasRetry
            ? null
            : SnackBarAction(
                label: loc.retry,
                onPressed: () async {
                  if (retrying || !current()) return;
                  retrying = true;
                  final remaining = <EditorSaveIssue>[];
                  var acted = false;
                  for (final issue in pending) {
                    if (!current()) return;
                    final retry = issue.retry;
                    if (retry == null) {
                      remaining.add(issue);
                      continue;
                    }
                    final updated = await retry();
                    if (updated != null) acted = true;
                    if (updated == false) remaining.add(issue);
                  }
                  // A newer snackbar may now be visible. Never remove it.
                  if (acted) show(remaining);
                },
              ),
      ),
    );
  }

  show(issues);
}

class WidgetsEditorSaveError extends StatelessWidget {
  const WidgetsEditorSaveError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxHeight: 64),
    child: SingleChildScrollView(
      child: Semantics(
        liveRegion: true,
        child: Text(
          message,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    ),
  );
}
