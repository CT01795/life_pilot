import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared day/editor routing. The editor saves, the caller publishes, and
/// only a newly created event in a different month changes the visible month.
Future<void> openCalendarEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  required bool Function() isCurrent,
  RouteViewScope? scope,
  required bool isNew,
  required DateTime Function() visibleMonth,
  required Future<void> Function(EventItem, DateTime?) onSaved,
  bool fromDayDialog = false,
}) => openEventEditor(
  context,
  builder: builder,
  isCurrent: isCurrent,
  scope: scope,
  onSaved: (saved) {
    final start = saved.startDate;
    final visible = visibleMonth();
    final destination =
        isNew &&
            start != null &&
            (start.year != visible.year || start.month != visible.month)
        ? DateTime(start.year, start.month)
        : null;
    return onSaved(saved, destination);
  },
  closeSource: fromDayDialog ? () => Navigator.pop(context) : null,
);
