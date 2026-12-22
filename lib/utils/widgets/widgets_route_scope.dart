import 'package:flutter/material.dart';

typedef RouteViewScope = ({Listenable changes, bool Function() isCurrent});

RouteViewScope inheritRouteViewScope(
  BuildContext context,
  RouteViewScope scope,
) {
  final parent = WidgetsRouteScope.maybeOf(context);
  if (parent == null) return scope;
  return (
    changes: Listenable.merge([scope.changes, parent.changes]),
    isCurrent: () => scope.isCurrent() && parent.isCurrent(),
  );
}

/// A child route may still be on screen when its source is removed underneath
/// it. Listen for that closure as well as the source's data and grant changes.
Future<void> runWithSourceRouteScope(
  BuildContext context,
  RouteViewScope source,
  Future<void> Function(RouteViewScope) run,
) async {
  if (!context.mounted || !source.isCurrent()) return;
  final route = ModalRoute.of(context);
  final closed = ValueNotifier(false);
  var finished = false;
  route?.popped.then((_) {
    if (!finished) closed.value = true;
  });
  try {
    await run((
      changes: Listenable.merge([source.changes, closed]),
      isCurrent: () =>
          !finished &&
          context.mounted &&
          !closed.value &&
          (route?.isActive ?? true) &&
          source.isCurrent(),
    ));
  } finally {
    finished = true;
    closed.dispose();
  }
}

Future<DateTime?> showScopedDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
  RouteViewScope? scope,
}) => _showScopedPicker(
  context,
  scope,
  (builder) => showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
    helpText: helpText,
    builder: builder,
  ),
);

Future<TimeOfDay?> showScopedTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  RouteViewScope? scope,
}) => _showScopedPicker(
  context,
  scope,
  (builder) => showTimePicker(
    context: context,
    initialTime: initialTime,
    builder: builder,
  ),
);

Future<T?> _showScopedPicker<T>(
  BuildContext context,
  RouteViewScope? scope,
  Future<T?> Function(TransitionBuilder?) showPicker,
) async {
  if (!context.mounted) return null;
  final inherited = WidgetsRouteScope.maybeOf(context);
  final scopes = [?inherited, ?scope];
  bool current() => scopes.every((scope) => scope.isCurrent());
  if (!current()) return null;
  final result = await showPicker(
    scopes.isEmpty
        ? null
        : (_, child) => WidgetsRouteScope(
            changes: Listenable.merge(scopes.map((scope) => scope.changes)),
            isCurrent: current,
            child: child!,
          ),
  );
  return context.mounted && current() ? result : null;
}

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

  static RouteViewScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_InheritedRouteScope>()?.scope;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    child: _InheritedRouteScope(
      scope: (changes: changes, isCurrent: isCurrent),
      child: child,
    ),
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

class _InheritedRouteScope extends InheritedWidget {
  const _InheritedRouteScope({required this.scope, required super.child});

  final RouteViewScope scope;

  @override
  bool updateShouldNotify(_InheritedRouteScope oldWidget) =>
      scope != oldWidget.scope;
}
