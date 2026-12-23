import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Shared day/editor routing. Only a newly created event in a different month
/// supplies a destination for optional navigation.
Future<void> openCalendarEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  required RouteViewScope scope,
  ({DateTime Function() visibleMonth, Future<void> Function(DateTime) goTo})?
  createdMonthNavigation,
  bool fromDayDialog = false,
}) => runWithSourceRouteScope(
  context,
  inheritRouteViewScope(context, scope),
  (source) => openEventEditor(
    context,
    builder: builder,
    scope: source,
    onSaved: createdMonthNavigation == null
        ? null
        : (saved) async {
            final start = saved.startDate;
            if (start == null) return;
            final visible = createdMonthNavigation.visibleMonth();
            if (start.year == visible.year && start.month == visible.month) {
              return;
            }
            await createdMonthNavigation.goTo(
              DateTime(start.year, start.month),
            );
          },
    closeSource: fromDayDialog ? () => Navigator.pop(context) : null,
  ),
);
