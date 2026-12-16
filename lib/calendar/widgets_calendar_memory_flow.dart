import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> runCalendarMemorySave(
  BuildContext context, {
  required String eventName,
  required RouteViewScope scope,
  required Future<bool> Function() readExisting,
  required Future<bool> Function(bool replaceExisting) save,
}) async {
  bool active() => context.mounted && scope.isCurrent();
  if (!active()) return false;
  final loc = AppLocalizations.of(context)!;
  void show(String message) {
    if (active()) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  try {
    final exists = await readExisting();
    if (!active()) return false;
    final confirmed = await showProtectedDialog<bool>(
      context: context,
      scope: (changes: scope.changes, isCurrent: active),
      builder: (dialog) => AlertDialog(
        content: Text(
          exists ? loc.memoryAddError : '${loc.memoryAdd}「$eventName」？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(loc.add),
          ),
        ],
      ),
    );
    if (!active()) return false;
    if (confirmed != true) return exists;
    final saved = await save(exists);
    if (!active()) return false;
    show(saved ? loc.memoryAddOk : loc.eventSaveFailed);
    return saved || exists;
  } catch (_) {
    show(loc.eventSaveFailed);
    return false;
  }
}
