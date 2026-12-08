import 'package:flutter/material.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Keep an editor pushed above the question list from showing a locked profile.
class WidgetsQuestionManagementLease extends StatelessWidget {
  const WidgetsQuestionManagementLease({
    super.key,
    required this.service,
    required this.child,
  });

  final ServiceGame? service;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final access = service?.offlineQuestionAccess;
    if (access == null) return child;
    return WidgetsRouteScope(
      changes: access,
      isCurrent: () => service!.offlineQuestionActive,
      child: child,
    );
  }
}
