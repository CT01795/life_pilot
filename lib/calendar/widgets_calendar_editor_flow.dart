import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared day/editor routing. Only a newly created event in a different month
/// supplies a destination for optional navigation.
Future<void> openCalendarEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  required RouteViewScope scope,
  required bool isNew,
  required DateTime Function() visibleMonth,
  Future<void> Function(EventItem, DateTime?)? onSaved,
  bool fromDayDialog = false,
}) => openEventEditor(
  context,
  builder: builder,
  scope: scope,
  onSaved: onSaved == null
      ? null
      : (saved) {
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
