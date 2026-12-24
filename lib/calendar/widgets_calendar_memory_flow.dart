import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_event_note.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> runCalendarMemorySave(
  BuildContext context, {
  required EventItem event,
  required RouteViewScope scope,
  required Future<bool> Function() readExisting,
  required Future<bool> Function(bool replaceExisting) save,
}) async {
  if (!context.mounted || !scope.isCurrent()) return false;
  final loc = AppLocalizations.of(context)!;
  final route = ModalRoute.of(context);
  var selected = false;
  await runWithSourceRouteScope(context, scope, (scope) async {
    bool canProceed() => scope.isCurrent() && route?.isCurrent != false;
    if (!canProceed()) return;
    final exists = await readWithProtectedRetry<bool>(
      context,
      scope: scope,
      read: () async {
        if (!canProceed()) return null;
        try {
          final exists = await readExisting();
          return canProceed() ? exists : null;
        } catch (_) {
          if (!canProceed()) return null;
          rethrow;
        }
      },
      errorTitle: (_) => event.name,
      errorMessage: (loc) => loc.calendarMemoryLookupFailed,
    );
    if (!context.mounted || exists == null || !canProceed()) return;
    final confirmed = await showProtectedDialog<bool>(
      context: context,
      scope: scope,
      builder: (dialog) => _CalendarMemoryConfirmation(
        event: event,
        overwrite: exists,
        isCurrent: scope.isCurrent,
      ),
    );
    if (!context.mounted || !canProceed()) return;
    // Canceling a replacement leaves the persisted memory selected.
    selected = exists;
    if (confirmed != true) return;
    var saved = false;
    try {
      saved = await save(exists);
    } catch (_) {
      // This failure belongs to the write, not the existence check.
    }
    if (!context.mounted || !canProceed()) {
      selected = false;
      return;
    }
    selected = saved || exists;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          !saved
              ? loc.eventSaveFailed
              : exists
              ? loc.calendarMemoryUpdated
              : loc.memoryAddOk,
        ),
      ),
    );
  });
  return selected && context.mounted && scope.isCurrent();
}

class _CalendarMemoryConfirmation extends StatelessWidget {
  const _CalendarMemoryConfirmation({
    required this.event,
    required this.overwrite,
    required this.isCurrent,
  });

  final EventItem event;
  final bool overwrite;
  final bool Function() isCurrent;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ink =
        (overwrite ? DashboardNotebookTone.clay : DashboardNotebookTone.sage)
            .accent(context);
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      scrollable: true,
      icon: Icon(
        overwrite ? Icons.edit_note_outlined : Icons.auto_stories_outlined,
        color: ink,
      ),
      title: Text(overwrite ? loc.calendarMemoryOverwriteTitle : loc.memoryAdd),
      content: SizedBox(
        width: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WidgetsCalendarEventNote(event: event, color: ink),
            const SizedBox(height: 12),
            if (overwrite) ...[
              Text(loc.calendarMemoryOverwriteDetails),
              const SizedBox(height: 8),
            ],
            Text(loc.calendarMemorySourceUnchanged),
          ],
        ),
      ),
      actions: [
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (isCurrent()) {
              Navigator.pop(context, true);
            }
          },
          child: Text(
            overwrite
                ? loc.calendarMemoryOverwriteAction
                : loc.calendarMemoryCreateAction,
          ),
        ),
      ],
    );
  }
}
