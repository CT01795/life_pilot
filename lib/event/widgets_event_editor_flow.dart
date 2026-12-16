import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// The editor owns persistence; this helper only delivers a successful result
/// to a source view that still owns the current route and account.
Future<void> openEventEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  required Future<void> Function(EventItem) onSaved,
  bool Function()? isCurrent,
  RouteViewScope? scope,
  VoidCallback? closeSource,
}) async {
  bool visible() =>
      context.mounted &&
      isCurrent?.call() != false &&
      scope?.isCurrent() != false &&
      ModalRoute.of(context)?.isCurrent == true;
  if (!visible()) return;
  final saved = await Navigator.of(context).push<EventItem>(
    MaterialPageRoute(
      builder: (editor) => scope == null
          ? builder(editor)
          : WidgetsRouteScope(
              changes: scope.changes,
              isCurrent: () => scope.isCurrent() && isCurrent?.call() != false,
              child: Builder(builder: builder),
            ),
    ),
  );
  if (saved == null || !visible()) return;
  await onSaved(saved);
  if (visible()) closeSource?.call();
}
