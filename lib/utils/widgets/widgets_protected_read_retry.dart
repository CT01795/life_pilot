import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Retry just the original read, without reopening the source view.
Future<T?> readWithProtectedRetry<T>(
  BuildContext context, {
  required RouteViewScope scope,
  required Future<T?> Function() read,
  String Function(AppLocalizations)? errorTitle,
  String Function(AppLocalizations)? errorMessage,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  while (current()) {
    try {
      final result = await read();
      return current() ? result : null;
    } catch (_) {
      if (!current()) return null;
      final loc = AppLocalizations.of(context)!;
      final retry = await showProtectedDialog<bool>(
        context: context,
        scope: (changes: scope.changes, isCurrent: current),
        builder: (dialog) => AlertDialog(
          title: errorTitle == null ? null : Text(errorTitle(loc)),
          content: Text(errorMessage?.call(loc) ?? loc.dashboardLoadFailed),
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
