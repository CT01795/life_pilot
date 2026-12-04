import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';

/// Keep the underlying day dialog open unless the editor actually saves.
Future<void> openCalendarEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  required Future<void> Function(EventItem) onSaved,
  VoidCallback? closeDay,
}) async {
  final saved = await Navigator.of(
    context,
  ).push<EventItem>(MaterialPageRoute(builder: builder));
  bool isCurrent() =>
      context.mounted && ModalRoute.of(context)?.isCurrent == true;
  if (saved == null || !isCurrent()) return;
  await onSaved(saved);
  if (isCurrent()) closeDay?.call();
}
