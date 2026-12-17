import 'package:flutter/material.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// The editor owns persistence; this helper only delivers a successful result
/// to a source view that still owns the current route and account.
Future<void> openEventEditor(
  BuildContext context, {
  required WidgetBuilder builder,
  Future<void> Function(EventItem)? onSaved,
  required RouteViewScope scope,
  VoidCallback? closeSource,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  bool visible() => current() && ModalRoute.of(context)?.isCurrent == true;
  if (!visible()) return;
  final saved = await Navigator.of(context).push<EventItem>(
    MaterialPageRoute(
      builder: (_) => WidgetsRouteScope(
        changes: scope.changes,
        isCurrent: current,
        child: Builder(builder: builder),
      ),
    ),
  );
  if (saved == null || !visible()) return;
  if (onSaved != null) await onSaved(saved);
  if (visible()) closeSource?.call();
}
