import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Retry just the original event read, without reopening the source view.
Future<EventItem?> readEventWithRetry(
  BuildContext context, {
  required RouteViewScope scope,
  required Future<EventItem> Function() read,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  while (current()) {
    try {
      final event = await read();
      return current() ? event : null;
    } catch (_) {
      if (!current()) return null;
      final loc = AppLocalizations.of(context)!;
      final retry = await showProtectedDialog<bool>(
        context: context,
        scope: (changes: scope.changes, isCurrent: current),
        builder: (dialog) => AlertDialog(
          content: Text(loc.dashboardLoadFailed),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.retry),
            ),
          ],
        ),
      );
      if (retry != true) return null;
    }
  }
  return null;
}
