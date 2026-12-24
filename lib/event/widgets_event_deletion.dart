import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/widgets/widgets_record_deletion_confirmation.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared confirmation and feedback. The supplied controller owns the write.
Future<bool> runEventDeletionWithResult(
  BuildContext context, {
  required String name,
  DateTime? date,
  DateTime? endDate,
  required Future<EventDeletionResult?> Function() remove,
  required RouteViewScope scope,
  String? Function(Object)? explainError,
}) async {
  bool canShow() => context.mounted && scope.isCurrent();
  if (!canShow()) return false;
  final loc = AppLocalizations.of(context)!;
  final confirmed = await confirmRecordDeletion(
    context,
    scope: scope,
    title: name,
    date: date,
    endDate: endDate,
  );
  if (!confirmed || !canShow()) return false;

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

  final EventDeletionResult? result;
  try {
    result = await remove();
  } catch (error, stackTrace) {
    logger.e('Delete event failed', error: error, stackTrace: stackTrace);
    notify(explainError?.call(error) ?? loc.deleteError, failed: true);
    return false;
  }
  if (result == null) return false;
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
        try {
          updated = await retryReminder();
        } catch (error, stackTrace) {
          logger.e(
            'Cancel reminder after deletion failed',
            error: error,
            stackTrace: stackTrace,
          );
        }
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
