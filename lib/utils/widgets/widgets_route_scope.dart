import 'package:flutter/material.dart';

typedef RouteViewScope = ({Listenable changes, bool Function() isCurrent});

Future<T?> showProtectedDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  RouteViewScope? scope,
}) {
  if (!context.mounted || scope?.isCurrent() == false) return Future.value();
  return showDialog<T>(
    context: context,
    builder: (context) => scope == null
        ? builder(context)
        : WidgetsRouteScope(
            changes: scope.changes,
            isCurrent: scope.isCurrent,
            child: builder(context),
          ),
  );
}

DialogRoute<T> protectedDialogRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  RouteViewScope? scope,
}) => DialogRoute<T>(
  context: context,
  builder: (context) => scope == null
      ? builder(context)
      : WidgetsRouteScope(
          changes: scope.changes,
          isCurrent: scope.isCurrent,
          child: builder(context),
        ),
);

/// Hides protected content immediately, then closes only the affected route.
/// Never pops a newer route such as a sign-in prompt above it.
class WidgetsRouteScope extends StatelessWidget {
  const WidgetsRouteScope({
    super.key,
    required this.changes,
    required this.isCurrent,
    required this.child,
  });

  final Listenable changes;
  final bool Function() isCurrent;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    child: child,
    builder: (context, child) {
      if (isCurrent()) return child!;
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route != null && route.isActive && !isCurrent()) {
          route.navigator?.removeRoute(route);
        }
      });
      return const SizedBox.shrink();
    },
  );
}
