import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Reveals inline validation on save, including sections just opened by the
/// editor. Moving the scroll position does not change the draft.
void revealEventSchedule({
  required BuildContext context,
  required GlobalKey anchor,
  required ScrollController scrollController,
  required bool atStart,
}) {
  void reveal({required bool canJump}) {
    if (!context.mounted) return;
    final target = anchor.currentContext;
    if (target != null) {
      unawaited(Scrollable.ensureVisible(target, alignment: .15));
    } else if (canJump && scrollController.hasClients) {
      scrollController.jumpTo(
        atStart
            ? scrollController.position.minScrollExtent
            : scrollController.position.maxScrollExtent,
      );
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => reveal(canJump: false),
      );
    }
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => reveal(canJump: true));
  WidgetsBinding.instance.ensureVisualUpdate();
}

/// Renders a draft range and hands confirmed picker values back to the editor.
/// Validation and normalization stay with the caller's Controller and Model.
class EventScheduleCards extends StatefulWidget {
  const EventScheduleCards({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.startTime,
    required this.endTime,
    required this.invalidDateRange,
    required this.captureScope,
    required this.onDateChanged,
    required this.onTimeChanged,
  });

  final DateTime? startDate, endDate;
  final TimeOfDay? startTime, endTime;
  final bool invalidDateRange;
  final RouteViewScope Function() captureScope;
  final void Function(DateTime, {required bool isStart}) onDateChanged;
  final TimeOfDay? Function(TimeOfDay, {required bool isStart}) onTimeChanged;

  @override
  State<EventScheduleCards> createState() => _EventScheduleCardsState();
}

class _EventScheduleCardsState extends State<EventScheduleCards> {
  TimeOfDay? _adjustedEndFrom;

  Future<void> _pickDate(bool start) async {
    final scope = widget.captureScope();
    final route = ModalRoute.of(context);
    final result = await showScopedDatePicker(
      context: context,
      scope: scope,
      initialDate:
          (start ? widget.startDate : widget.endDate) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (result == null ||
        !mounted ||
        !scope.isCurrent() ||
        route?.isCurrent == false) {
      return;
    }
    widget.onDateChanged(result, isStart: start);
    setState(() => _adjustedEndFrom = null);
  }

  Future<void> _pickTime(bool start) async {
    final scope = widget.captureScope();
    final route = ModalRoute.of(context);
    final result = await showScopedTimePicker(
      context: context,
      scope: scope,
      initialTime:
          (start ? widget.startTime : widget.endTime) ?? TimeOfDay.now(),
    );
    if (result == null ||
        !mounted ||
        !scope.isCurrent() ||
        route?.isCurrent == false) {
      return;
    }
    final adjusted = widget.onTimeChanged(result, isStart: start);
    setState(() => _adjustedEndFrom = adjusted);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final startDate = widget.startDate;
    final endDate = widget.endDate;
    final crossDay =
        startDate != null &&
        endDate != null &&
        endDate.isAfter(startDate) &&
        !DateUtils.isSameDay(startDate, endDate);
    final format = DateFormat.yMd(loc.localeName);
    final adjusted = _adjustedEndFrom;

    Widget card({required bool start}) {
      final date = start ? startDate : endDate;
      final time = start ? widget.startTime : widget.endTime;
      return _ScheduleCard(
        color: (start ? DashboardNotebookTone.sage : DashboardNotebookTone.clay)
            .accent(context),
        dateLabel: start ? loc.startDate : loc.endDate,
        dateValue: date == null
            ? loc.eventScheduleDateUnset
            : format.format(date),
        timeLabel: start ? loc.startTime : loc.endTime,
        timeValue: time?.format(context) ?? loc.eventScheduleTimeUnset,
        badge: !start && crossDay ? loc.eventScheduleCrossDay : null,
        dateError: !start && widget.invalidDateRange
            ? loc.invalidEventDateRange
            : null,
        timeNotice: !start && adjusted != null
            ? loc.eventScheduleTimeAligned(adjusted.format(context))
            : null,
        onDateTap: () => _pickDate(start),
        onTimeTap: () => _pickTime(start),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final start = card(start: true);
        final end = card(start: false);
        if (constraints.maxWidth < 360 ||
            MediaQuery.textScalerOf(context).scale(14) > 21) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [start, const SizedBox(height: 8), end],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: start),
            const SizedBox(width: 8),
            Expanded(child: end),
          ],
        );
      },
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.color,
    required this.dateLabel,
    required this.dateValue,
    required this.timeLabel,
    required this.timeValue,
    required this.badge,
    required this.dateError,
    required this.timeNotice,
    required this.onDateTap,
    required this.onTimeTap,
  });

  final Color color;
  final String dateLabel, dateValue, timeLabel, timeValue;
  final String? badge, dateError, timeNotice;
  final VoidCallback onDateTap, onTimeTap;

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Material(
      color: color.withValues(alpha: .08),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: dateError == null ? color.withValues(alpha: .23) : errorColor,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ScheduleField(
            icon: Icons.calendar_today_outlined,
            color: dateError == null ? color : errorColor,
            label: dateLabel,
            value: dateValue,
            badge: badge,
            message: dateError,
            onTap: onDateTap,
          ),
          Divider(height: 1, color: color.withValues(alpha: .20)),
          _ScheduleField(
            icon: Icons.schedule_rounded,
            color: color,
            label: timeLabel,
            value: timeValue,
            message: timeNotice,
            onTap: onTimeTap,
          ),
        ],
      ),
    );
  }
}

class _ScheduleField extends StatelessWidget {
  const _ScheduleField({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onTap,
    this.badge,
    this.message,
  });

  final IconData icon;
  final Color color;
  final String label, value;
  final String? badge, message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 17, color: color)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: text.labelMedium),
                    Text(value, style: text.titleSmall),
                    if (badge case final badge?)
                      Text(
                        badge,
                        style: text.labelMedium?.copyWith(color: color),
                      ),
                    if (message case final message?)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          message,
                          style: text.bodySmall?.copyWith(color: color),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
