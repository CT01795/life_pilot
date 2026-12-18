import 'package:flutter/material.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Nested routes must carry the originating scope across the navigator.
RouteViewScope? questionManagementScope(
  BuildContext context,
  ServiceGame? service,
) {
  final inherited = WidgetsRouteScope.maybeOf(context);
  if (inherited != null) return inherited;
  final access = service?.offlineQuestionAccess;
  return access == null
      ? null
      : (changes: access, isCurrent: () => service!.offlineQuestionActive);
}

Future<bool?> openGameQuestionRoute(
  BuildContext context, {
  required Widget child,
  RouteViewScope? scope,
}) async {
  bool current() => context.mounted && scope?.isCurrent() != false;
  if (!current() || ModalRoute.of(context)?.isCurrent == false) return null;
  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => scope == null
          ? child
          : WidgetsRouteScope(
              changes: scope.changes,
              isCurrent: current,
              child: child,
            ),
    ),
  );
  return current() ? result : null;
}
