import 'package:flutter/material.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/calendar/widgets_schedule_datetime_dialog.dart';
import 'package:life_pilot/utils/app_navigator.dart' as app_navigator;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<bool> showConfirmationDialog({
  BuildContext? context,
  required String content,
  required String confirmText,
  required String cancelText,
}) async {
  final source = context ?? app_navigator.navigatorKey.currentState?.context;
  if (source == null || !source.mounted) return false;
  final scope = WidgetsRouteScope.maybeOf(source);

  final confirmed = await showProtectedDialog<bool>(
    context: source,
    scope: scope,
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
  return confirmed == true && source.mounted && scope?.isCurrent() != false;
}

Future<ScheduleDateTimeChoice?> confirmEventTransfer({
  required BuildContext context,
  required var event,
  required AppLocalizations loc,
  required bool isAlreadyAdded,
}) async {
  final now = DateTime.now();
  final initialDate = initialRecommendedScheduleDate(
    sourceDate: event.startDate is DateTime
        ? event.startDate as DateTime
        : null,
    currentDateTime: now,
  );
  final initialTime = initialRecommendedScheduleTime(
    selectedDate: initialDate,
    sourceTime: event.startTime is TimeOfDay
        ? event.startTime as TimeOfDay
        : null,
    currentDateTime: now,
  );
  return showScheduleDateTimeDialog(
    context,
    title: parseStringValue(event.name),
    initialDate: initialDate,
    initialTime: initialTime,
    description: isAlreadyAdded ? loc.scheduleDuplicateConfirmation : null,
  );
}
