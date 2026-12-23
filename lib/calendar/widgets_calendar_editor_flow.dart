import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// A day dialog stays on its original date. Only creation from the month
/// toolbar can move the calendar to the saved event's month.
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
    onSaved: fromDayDialog || createdMonthNavigation == null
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
  ),
);
