import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

/// Storage settings may change storage themselves; their parent follows login only.
RouteViewScope captureSignedInAccountRouteScope(ControllerAuth auth) {
  final account = auth.currentAccount;
  final revision = auth.accountScopeRevision;
  return (
    changes: auth,
    isCurrent: () =>
        !auth.notifierDisposed &&
        auth.isLoggedIn &&
        account != null &&
        auth.currentAccount == account &&
        auth.accountScopeRevision == revision,
  );
}

RouteViewScope capturePersonalDataRouteScope(ControllerAuth auth) {
  ModelPersonalDataScope currentScope() => ModelPersonalDataScope(
    account: auth.currentAccount,
    storage: auth.preferredStorage,
    revision: auth.personalDataRevision,
  );
  final initial = currentScope();
  final wasLoggedIn = auth.isLoggedIn;
  return (
    changes: auth,
    isCurrent: () =>
        !auth.notifierDisposed &&
        !auth.accountVerificationBlocked &&
        auth.isLoggedIn == wasLoggedIn &&
        currentScope() == initial,
  );
}

class WidgetsPersonalDataRouteScope extends StatefulWidget {
  const WidgetsPersonalDataRouteScope({super.key, required this.child});

  final Widget child;

  @override
  State<WidgetsPersonalDataRouteScope> createState() =>
      _WidgetsPersonalDataRouteScopeState();
}

class _WidgetsPersonalDataRouteScopeState
    extends State<WidgetsPersonalDataRouteScope> {
  late final _scope = capturePersonalDataRouteScope(
    context.read<ControllerAuth>(),
  );

  @override
  Widget build(BuildContext context) {
    final scope = inheritRouteViewScope(context, _scope);
    return WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: widget.child,
    );
  }
}
