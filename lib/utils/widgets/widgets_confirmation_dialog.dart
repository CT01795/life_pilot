import 'package:flutter/material.dart';
import 'package:life_pilot/utils/app_navigator.dart' as app_navigator;
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> showConfirmationDialog({
  BuildContext? context,
  RouteViewScope? scope,
  required String content,
  required String confirmText,
  required String cancelText,
}) async {
  final source = context ?? app_navigator.navigatorKey.currentState?.context;
  if (source == null || !source.mounted) return false;
  final activeScope = scope ?? WidgetsRouteScope.maybeOf(source);

  final confirmed = await showProtectedDialog<bool>(
    context: source,
    scope: activeScope,
    builder: (context) => AlertDialog(
      content: Text(content),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmText, style: TextStyle(color: Colors.red)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText, style: TextStyle(color: Colors.black)),
        ),
      ],
    ),
  );
  return confirmed == true &&
      source.mounted &&
      activeScope?.isCurrent() != false;
}
