import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared confirmation and feedback. The supplied controller owns the write.
Future<bool> runEventDeletion(
  BuildContext context, {
  required String name,
  required Future<void> Function() remove,
  required RouteViewScope scope,
  String? Function(Object)? explainError,
}) => runEventDeletionWithResult(
  context,
  name: name,
  scope: scope,
  explainError: explainError,
  remove: () async {
    await remove();
    return const EventDeletionResult();
  },
);

Future<bool> runEventDeletionWithResult(
  BuildContext context, {
  required String name,
  required Future<EventDeletionResult> Function() remove,
  required RouteViewScope scope,
  String? Function(Object)? explainError,
}) async {
  bool canShow() => context.mounted && scope.isCurrent();
  if (!canShow()) return false;
  final loc = AppLocalizations.of(context)!;
  final confirmed = await showProtectedDialog<bool>(
    context: context,
    scope: (changes: scope.changes, isCurrent: canShow),
    builder: (dialog) => AlertDialog(
      content: Text('${loc.eventDelete}「$name」？'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(loc.delete),
        ),
      ],
    ),
  );
  if (confirmed != true || !canShow()) return false;

  void notify(String message, {bool failed = false, VoidCallback? onRetry}) {
    if (!canShow()) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed ? Theme.of(context).colorScheme.error : null,
          action: onRetry == null
              ? null
              : SnackBarAction(label: loc.retry, onPressed: onRetry),
        ),
      );
  }

  final EventDeletionResult result;
  try {
    result = await remove();
  } catch (error, stackTrace) {
    logger.e('Delete event failed', error: error, stackTrace: stackTrace);
    notify(explainError?.call(error) ?? loc.deleteError, failed: true);
    return false;
  }
  final retryReminder = result.retryReminder;
  if (retryReminder == null) {
    notify(loc.deleteOk);
  } else {
    var running = false;
    var updated = false;
    Future<void> retry() async {
      if (running || updated || !canShow()) return;
      running = true;
      try {
        updated = await retryReminder();
        if (updated) {
          notify(loc.deleteOk);
        } else {
          notify(
            '${loc.deleteOk}\n${loc.dataCleanupRemindersFailed}',
            onRetry: retry,
          );
        }
      } finally {
        running = false;
      }
    }

    notify(
      '${loc.deleteOk}\n${loc.dataCleanupRemindersFailed}',
      onRetry: retry,
    );
  }
  return true;
}
