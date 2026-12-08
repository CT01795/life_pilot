import 'package:flutter/material.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Detaches an open game as soon as its unlocked account is no longer active.
class WidgetsOfflineGameLease extends StatelessWidget {
  const WidgetsOfflineGameLease({
    required this.service,
    required this.child,
    super.key,
  });

  final ServiceOfflineGame service;
  final Widget child;

  @override
  Widget build(BuildContext context) => WidgetsRouteScope(
    changes: service.leaseChanges,
    isCurrent: () => service.isUnlocked,
    child: child,
  );
}
