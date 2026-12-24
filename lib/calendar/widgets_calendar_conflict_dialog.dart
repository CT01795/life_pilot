import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/model_calendar_schedule_conflict.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> confirmCalendarConflict(
  BuildContext context, {
  required CalendarScheduleConflictReport report,
  required RouteViewScope scope,
  required bool Function() maySave,
}) async {
  if (report.draft == null || report.conflicts.isEmpty) return false;
  var accepted = false;
  await runWithSourceRouteScope(context, scope, (scope) async {
    final result = await showProtectedDialog<bool>(
      context: context,
      scope: scope,
      builder: (_) => _CalendarConflictDialog(
        report: report,
        scope: scope,
        maySave: maySave,
      ),
    );
    accepted = result == true && scope.isCurrent() && maySave();
  });
  return accepted;
}

class _CalendarConflictDialog extends StatelessWidget {
  const _CalendarConflictDialog({
    required this.report,
    required this.scope,
    required this.maySave,
  });

  final CalendarScheduleConflictReport report;
  final RouteViewScope scope;
  final bool Function() maySave;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final clay = DashboardNotebookTone.clay.accent(context);
    final honey = DashboardNotebookTone.honey.accent(context);
    final sage = DashboardNotebookTone.sage.accent(context);
    final theme = Theme.of(context);
    final date = DateFormat.yMMMd(loc.localeName);
    final time = MaterialLocalizations.of(context);
    String stamp(DateTime value) => time.formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    String range(CalendarConflictInterval interval) {
      final (:start, :end) = interval;
      return DateUtils.isSameDay(start, end)
          ? '${date.format(start)} · ${stamp(start)} – ${stamp(end)}'
          : '${date.format(start)} · ${stamp(start)} – ${date.format(end)} · ${stamp(end)}';
    }

    final draft = _ConflictNote(
      label: loc.calendarConflictDraft,
      name: report.draftName,
      times: range(report.draft!),
      color: sage,
    );
    final existing = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final conflict in report.conflicts)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ConflictNote(
              label: loc.calendarConflictExisting,
              name: conflict.existingName,
              times: range(conflict.existing),
              color: clay,
              overlap: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: honey.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${loc.calendarConflictOverlap} · ${range(conflict.overlap)}',
                  style: theme.textTheme.labelLarge?.copyWith(color: honey),
                ),
              ),
            ),
          ),
      ],
    );
    return ListenableBuilder(
      listenable: scope.changes,
      builder: (context, _) => AlertDialog(
        backgroundColor: notebookPaper(context),
        scrollable: true,
        icon: Icon(Icons.schedule_outlined, color: clay),
        title: Text(loc.calendarConflictTitle),
        content: SizedBox(
          width: 660,
          child: MediaQuery.sizeOf(context).width >= 680
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: draft),
                    const SizedBox(width: 12),
                    Expanded(child: existing),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [draft, const SizedBox(height: 10), existing],
                ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(loc.calendarConflictBackToEdit),
          ),
          if (maySave())
            FilledButton(
              onPressed: () {
                if (scope.isCurrent() && maySave()) {
                  Navigator.pop(context, true);
                }
              },
              child: Text(loc.calendarConflictSaveAnyway),
            ),
        ],
      ),
    );
  }
}

class _ConflictNote extends StatelessWidget {
  const _ConflictNote({
    required this.label,
    required this.name,
    required this.times,
    required this.color,
    this.overlap,
  });

  final String label, name, times;
  final Color color;
  final Widget? overlap;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        border: Border.all(color: color.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: styles.labelLarge?.copyWith(color: color)),
          if (name.trim().isNotEmpty) Text(name, style: styles.titleMedium),
          Text(times),
          if (overlap != null) const SizedBox(height: 6),
          ?overlap,
        ],
      ),
    );
  }
}
