import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/calendar/controller_calendar_memory_selection.dart';
import 'package:life_pilot/calendar/widgets_calendar_day_card.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_deletion_result.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:life_pilot/event/widgets_event_weather.dart';

class CalendarDayActions {
  const CalendarDayActions({
    this.ownerColor = Colors.lightBlue,
    this.sharedBy,
    this.delete,
    this.onAccounting,
    this.onPoints,
    this.onCopy,
    this.onOpenMap,
    this.onOpenLink,
    this.saveMemory,
    this.alarm,
    this.edit,
  });

  final Color ownerColor;
  final String? sharedBy;
  final Future<EventDeletionResult> Function()? delete;
  final VoidCallback? onAccounting, onPoints, onCopy, alarm, edit;
  final Future<bool> Function(EventViewModel)? onOpenMap, onOpenLink;
  final Future<bool> Function()? saveMemory;
}

/// Renders the current day and owns the lifetime of its memory selection.
class CalendarDayView extends StatefulWidget {
  const CalendarDayView({
    super.key,
    required this.date,
    required this.changes,
    required this.scope,
    required this.events,
    required this.memorySource,
    required this.onAdd,
    required this.actions,
    this.offline = false,
    this.weather,
  });

  final DateTime date;
  final Listenable changes;
  final RouteViewScope scope;
  final List<EventItem> Function() events;
  final CalendarMemorySource memorySource;
  final void Function(BuildContext) onAdd;
  final CalendarDayActions Function(BuildContext, EventItem) actions;
  final bool offline;
  final EventForecastSource? weather;

  @override
  State<CalendarDayView> createState() => _CalendarDayViewState();
}

class _CalendarDayViewState extends State<CalendarDayView> {
  late final ControllerCalendarMemorySelection _memories;

  @override
  void initState() {
    super.initState();
    _memories = ControllerCalendarMemorySelection.forDay(
      (ids) => widget.memorySource.read(ids),
      changes: widget.changes,
      events: () => widget.events(),
      memoryIdForEvent: (event) => widget.memorySource.idForEvent(event),
      isCurrent: () => widget.memorySource.isCurrent(),
    );
  }

  @override
  void dispose() {
    _memories.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => WidgetsRouteScope(
    changes: widget.scope.changes,
    isCurrent: widget.scope.isCurrent,
    child: ListenableBuilder(
      listenable: widget.changes,
      builder: (context, _) {
        final events = widget.events();
        return _CalendarDayDialogFrame(
          date: widget.date,
          count: events.length,
          onAdd: () => widget.onAdd(context),
          onClose: () => Navigator.pop(context),
          eventBuilder: (_, index) {
            final event = events[index];
            final actions = widget.actions(context, event);
            final delete = actions.delete;
            return CalendarDayCard(
              key: ValueKey((event.account, event.id)),
              event: event,
              offline: widget.offline,
              weather: widget.weather,
              ownerColor: actions.ownerColor,
              sharedBy: actions.sharedBy,
              onDelete: delete == null
                  ? null
                  : () => runEventDeletionWithResult(
                      context,
                      name: event.name,
                      date: event.startDate,
                      endDate: event.endDate,
                      scope: widget.scope,
                      remove: delete,
                    ),
              onAccounting: actions.onAccounting,
              onPoints: actions.onPoints,
              onCopy: actions.onCopy,
              onOpenMap: actions.onOpenMap,
              onOpenLink: actions.onOpenLink,
              trailing: _CalendarDayActionBinding(
                memoryId: widget.memorySource.idForEvent(event),
                hasAlarm: event.reminderOptions.isNotEmpty,
                memories: _memories,
                isCurrent: () => context.mounted && widget.scope.isCurrent(),
                saveMemory: actions.saveMemory,
                alarm: actions.alarm,
                edit: actions.edit,
              ),
            );
          },
        );
      },
    ),
  );
}

class _CalendarDayDialogFrame extends StatelessWidget {
  const _CalendarDayDialogFrame({
    required this.date,
    required this.count,
    required this.eventBuilder,
    required this.onAdd,
    required this.onClose,
  });
  final DateTime date;
  final int count;
  final IndexedWidgetBuilder eventBuilder;
  final VoidCallback onAdd;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final sage = DashboardNotebookTone.sage.accent(context);
    final paper = notebookPaper(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: Insets.h6,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 760,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Material(
          color: paper,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 12),
            itemCount: (count == 0 ? 1 : count) + 1,
            itemBuilder: (context, index) {
              if (index != 0) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: count == 0
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              Icon(
                                Icons.event_note_outlined,
                                color: sage,
                                size: 32,
                              ),
                              Gaps.h8,
                              Text(
                                loc.calendarDayEmpty,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : eventBuilder(context, index - 1),
                );
              }
              return ColoredBox(
                color: sage.withValues(alpha: .10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat.EEEE(
                                      loc.localeName,
                                    ).format(date),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: sage,
                                    ),
                                  ),
                                  Text(
                                    DateFormat.MMMd(
                                      loc.localeName,
                                    ).format(date),
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: loc.close,
                            icon: const Icon(Icons.close),
                            onPressed: onClose,
                          ),
                        ],
                      ),
                      Tooltip(
                        message: loc.add,
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(foregroundColor: sage),
                          onPressed: onAdd,
                          icon: const Icon(Icons.add),
                          label: Text(loc.addSchedule),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Presentation only: the day dialog decides what can be edited and saved.
class _CalendarDayActions extends StatelessWidget {
  const _CalendarDayActions({
    this.memory,
    this.memorySelected = false,
    this.savingMemory = false,
    this.alarm,
    this.hasAlarm = false,
    this.edit,
  });

  final ValueChanged<bool>? memory;
  final VoidCallback? alarm, edit;
  final bool memorySelected, savingMemory, hasAlarm;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Wrap(
      children: [
        if (memory != null)
          Tooltip(
            message: loc.addToMemoryHint,
            child: Checkbox(
              value: memorySelected,
              onChanged: savingMemory
                  ? null
                  : (value) => memory!(value ?? false),
            ),
          ),
        if (alarm != null)
          IconButton(
            icon: Icon(
              hasAlarm ? Icons.alarm_on_rounded : Icons.alarm_rounded,
              color: hasAlarm ? Colors.blue : null,
            ),
            tooltip: loc.setAlarm,
            onPressed: alarm,
          ),
        if (edit != null)
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: loc.edit,
            onPressed: edit,
          ),
      ],
    );
  }
}

class _CalendarDayActionBinding extends StatelessWidget {
  const _CalendarDayActionBinding({
    required this.memoryId,
    required this.hasAlarm,
    required this.memories,
    required this.isCurrent,
    this.saveMemory,
    this.alarm,
    this.edit,
  });

  final String memoryId;
  final bool hasAlarm;
  final ControllerCalendarMemorySelection memories;
  final bool Function() isCurrent;
  final Future<bool> Function()? saveMemory;
  final VoidCallback? alarm, edit;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: memories,
    builder: (_, _) => _CalendarDayActions(
      memorySelected: memories.added(memoryId),
      savingMemory: memories.busy(memoryId),
      memory: saveMemory == null
          ? null
          : (checked) async {
              if (!isCurrent()) return;
              try {
                await memories.setSelected(memoryId, checked, saveMemory!);
              } catch (_) {
                if (context.mounted && isCurrent()) {
                  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.eventSaveFailed,
                      ),
                    ),
                  );
                }
              }
            },
      hasAlarm: hasAlarm,
      alarm: alarm,
      edit: edit,
    ),
  );
}
