import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_event_note.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// Shows the draft rows in the order supplied by the editor.
class CalendarSubEventTimeline extends StatelessWidget {
  const CalendarSubEventTimeline({
    super.key,
    required this.rows,
    required this.expandedId,
    required this.expandedHeaderKey,
    required this.onToggle,
    required this.onAdd,
    required this.buildEditor,
  });

  final List<EventItem> rows;
  final String? expandedId;
  final GlobalKey expandedHeaderKey;
  final ValueChanged<String> onToggle;
  final VoidCallback onAdd;
  final Widget Function(String id) buildEditor;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ink = DashboardNotebookTone.lilac.accent(context);
    final add = OutlinedButton.icon(
      onPressed: onAdd,
      icon: const Icon(Icons.add_rounded),
      label: Text(loc.calendarAddSubEvent),
    );
    if (rows.isEmpty) {
      return Align(alignment: AlignmentDirectional.centerStart, child: add);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(Icons.route_outlined, size: 20, color: ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                loc.calendarSubEvents,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < rows.length; index++)
          _TimelineRow(
            key: ValueKey(rows[index].id),
            event: rows[index],
            ink: ink,
            first: index == 0,
            last: index == rows.length - 1,
            expanded: rows[index].id == expandedId,
            headerKey: rows[index].id == expandedId ? expandedHeaderKey : null,
            onToggle: onToggle,
            editor: rows[index].id == expandedId
                ? buildEditor(rows[index].id)
                : null,
          ),
        Align(alignment: AlignmentDirectional.centerStart, child: add),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    super.key,
    required this.event,
    required this.ink,
    required this.first,
    required this.last,
    required this.expanded,
    required this.headerKey,
    required this.onToggle,
    required this.editor,
  });

  final EventItem event;
  final Color ink;
  final bool first, last, expanded;
  final Key? headerKey;
  final ValueChanged<String> onToggle;
  final Widget? editor;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final name = event.name.trim();
    final place = [
      event.city.trim(),
      event.location.trim(),
    ].where((part) => part.isNotEmpty).toSet().join(' · ');
    return Stack(
      children: [
        if (!first)
          PositionedDirectional(
            start: 9,
            top: 0,
            width: 2,
            height: 22,
            child: ColoredBox(color: ink.withValues(alpha: .26)),
          ),
        if (!last)
          PositionedDirectional(
            start: 9,
            top: 22,
            bottom: 0,
            width: 2,
            child: ColoredBox(color: ink.withValues(alpha: .26)),
          ),
        PositionedDirectional(
          start: 5,
          top: 17,
          child: DecoratedBox(
            decoration: BoxDecoration(color: ink, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: 10),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 24, bottom: 8),
          child: Material(
            color: ink.withValues(alpha: .08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
              side: BorderSide(color: ink.withValues(alpha: .24)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  expanded: expanded,
                  child: ListTile(
                    key: headerKey,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                    title: Text(
                      name.isEmpty ? loc.calendarUntitledSubEvent : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    subtitle: Text(
                      [
                        calendarEventDateLabel(context, event),
                        if (place.isNotEmpty) place,
                      ].join('\n'),
                    ),
                    trailing: Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    onTap: () => onToggle(event.id),
                  ),
                ),
                if (editor case final editor?)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: editor,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
