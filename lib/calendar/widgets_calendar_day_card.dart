import 'package:flutter/material.dart';
import 'package:life_pilot/calendar/widgets_calendar_card.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// A day-dialog card only renders the actions supplied by its source.
class CalendarDayCard extends StatelessWidget {
  const CalendarDayCard({
    super.key,
    required this.event,
    this.offline = false,
    this.weather,
    this.ownerColor = Colors.lightBlue,
    this.sharedBy,
    this.onDelete,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onOpenMap,
    this.onOpenLink,
    this.trailing,
  });

  final EventItem event;
  final bool offline;
  final EventForecastSource? weather;
  final Color ownerColor;
  final String? sharedBy;
  final VoidCallback? onDelete, onAccounting, onPoints, onCopy;
  final Future<bool> Function(EventViewModel)? onOpenMap, onOpenLink;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final view = EventViewModel.buildEventViewModel(
      event: event,
      parentLocation: '',
      canDelete: onDelete != null,
      showSubEvents: true,
      loc: loc,
      tableName: TableNames.calendarEvents,
    );
    final theme = Theme.of(context);
    final accent = event.isHoliday
        ? DashboardNotebookTone.clay.accent(context)
        : ownerColor;
    final paper = notebookPaper(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: Color.alphaBlend(accent.withValues(alpha: .08), paper),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: accent.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: BorderDirectional(start: BorderSide(color: accent, width: 4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sharedBy case final owner?)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 0),
                child: Row(
                  children: [
                    const Icon(Icons.lock_outline, size: 16),
                    Gaps.w8,
                    Expanded(
                      child: Text(
                        loc.calendarSharedBy(owner),
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ],
                ),
              ),
            if (!event.isHoliday && event.isCompleted)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 0),
                child: Text(
                  loc.eventCompleted,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            WidgetsCalendarCard(
              eventViewModel: view,
              offline: offline,
              weather: weather,
              onDelete: onDelete,
              onAccounting: onAccounting,
              onPoints: onPoints,
              onCopy: onCopy,
              onOpenMap: onOpenMap == null ? null : () => onOpenMap!(view),
              onOpenLink: onOpenLink == null ? null : () => onOpenLink!(view),
              onOpenSubLink: onOpenLink,
              trailing: trailing,
            ),
          ],
        ),
      ),
    );
  }
}
