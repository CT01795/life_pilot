import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/page_event_add.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

enum EventCopyDestination {
  calendar(TableNames.calendarEvents, Icons.calendar_month_outlined),
  memory(TableNames.memoryTrace, Icons.auto_stories_outlined),
  recommendedEvent(TableNames.recommendEvents, Icons.event_outlined),
  recommendedAttraction(TableNames.recommendPlaces, Icons.place_outlined);

  const EventCopyDestination(this.tableName, this.icon);

  final String tableName;
  final IconData icon;

  String label(AppLocalizations loc) => switch (this) {
    calendar => loc.personalEvent,
    memory => loc.memoryTrace,
    recommendedEvent => loc.recommendEvent,
    recommendedAttraction => loc.recommendPlaces,
  };
}

EventItem buildEventCopyTemplate(
  EventItem source, {
  required String currentAccount,
}) {
  EventItem clone(EventItem item) => EventItem.fromJson(json: item.toJson())
    ..id = const Uuid().v4()
    ..account = currentAccount
    ..isCompleted = false
    ..isHoliday = false
    ..isTaiwanHoliday = false
    ..isApproved = false
    ..isLike = null
    ..isDislike = null
    ..pageViews = 0
    ..cardClicks = 0
    ..saves = 0
    ..registrationClicks = 0
    ..likeCounts = 0
    ..dislikeCounts = 0
    ..subEvents = item.subEvents.map(clone).toList(growable: false);

  return clone(source);
}

Future<EventCopyDestination?> _showEventCopyDestinationSheet(
  BuildContext context,
  Iterable<EventCopyDestination> destinations,
  RouteViewScope scope,
) {
  final loc = AppLocalizations.of(context)!;
  return showModalBottomSheet<EventCopyDestination>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text(
                    loc.copyToPage,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  subtitle: Text(loc.copyContentHint),
                ),
                for (final item in destinations)
                  ListTile(
                    leading: Icon(item.icon),
                    title: Text(item.label(loc)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(sheetContext, item),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

typedef EventCopyResult = ({EventCopyDestination destination, EventItem event});
typedef EventCopyEditor = ({WidgetBuilder builder, VoidCallback? dispose});

/// Keep the source visible after cancellation and only close its own route.
Future<void> copyFromEventDetails<T>(
  BuildContext context,
  Future<T?> Function() copy,
) async {
  bool isCurrent() =>
      context.mounted && ModalRoute.of(context)?.isCurrent == true;
  if (!isCurrent()) return;
  final result = await copy();
  if (result != null && isCurrent()) Navigator.of(context).pop();
}

/// Shares selection and navigation without giving the view responsibility for
/// saving or refreshing either source.
Future<EventCopyResult?> runEventCopyFlow({
  required BuildContext context,
  required String account,
  Iterable<EventCopyDestination> destinations = EventCopyDestination.values,
  required RouteViewScope scope,
  required Future<EventItem> Function() loadSource,
  required EventCopyEditor Function(EventCopyDestination, EventItem) editorFor,
}) async {
  final options = destinations.toList(growable: false);
  bool current() => context.mounted && scope.isCurrent();
  if (options.isEmpty || !current()) return null;
  final protectedScope = (changes: scope.changes, isCurrent: current);
  final destination = await _showEventCopyDestinationSheet(
    context,
    options,
    protectedScope,
  );
  if (destination == null || !current()) return null;
  EventItem source;
  while (true) {
    try {
      source = await loadSource();
      break;
    } catch (_) {
      if (!current()) return null;
      final loc = AppLocalizations.of(context)!;
      final retry = await showProtectedDialog<bool>(
        context: context,
        scope: protectedScope,
        builder: (dialog) => AlertDialog(
          content: Text(loc.dashboardLoadFailed),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.retry),
            ),
          ],
        ),
      );
      if (retry != true || !current()) return null;
    }
  }
  if (!current()) return null;

  final editor = editorFor(
    destination,
    buildEventCopyTemplate(source, currentAccount: account),
  );
  try {
    final event = await Navigator.of(context).push<EventItem>(
      MaterialPageRoute(
        builder: (context) => WidgetsRouteScope(
          changes: protectedScope.changes,
          isCurrent: protectedScope.isCurrent,
          child: editor.builder(context),
        ),
      ),
    );
    return event == null || !current()
        ? null
        : (destination: destination, event: event);
  } finally {
    editor.dispose?.call();
  }
}

Future<EventItem?> copyEventToAnotherPage({
  required BuildContext context,
  required EventItem event,
  ControllerEvent? sourceController,
  Future<EventItem> Function()? loadSource,
}) async {
  final auth = context.read<ControllerAuth>();
  final currentAccount = auth.currentAccount ?? '';
  if (currentAccount.isEmpty) return null;

  final scope = capturePersonalDataRouteScope(auth);
  bool isCurrent() => context.mounted && scope.isCurrent();
  final result = await runEventCopyFlow(
    context: context,
    account: currentAccount,
    scope: scope,
    loadSource: loadSource ?? () async => event,
    editorFor: (destination, template) {
      if (destination == EventCopyDestination.calendar) {
        final calendar = context.read<ControllerCalendar>();
        return (
          builder: (_) => PageCalendarAdd(
            controllerCalendar: calendar,
            templateEvent: template,
            publishCopyOnReturn: true,
          ),
          dispose: null,
        );
      }
      final targetController = ControllerEvent(
        auth: auth,
        serviceEvent: context.read<ServiceEvent>(),
        serviceWeather: context.read<ServiceWeather>(),
        modelEvent: ModelEvent(),
        tableName: destination.tableName,
        toTableName: destination == EventCopyDestination.memory
            ? null
            : TableNames.calendarEvents,
      );
      return (
        builder: (_) => destination == EventCopyDestination.memory
            ? PageMemoryAdd(
                controllerEvent: targetController,
                templateEvent: template,
              )
            : PageEventAdd(
                controllerEvent: targetController,
                templateEvent: template,
              ),
        dispose: targetController.dispose,
      );
    },
  );
  if (result == null || !isCurrent()) return null;
  final (destination: destination, event: created) = result;
  if (destination == EventCopyDestination.calendar) {
    final calendar = context.read<ControllerCalendar>();
    if (!calendar.notifierDisposed) {
      await calendar.publishCopiedEvent(created);
    }
  } else if (sourceController != null &&
      destination.tableName == sourceController.fromTableName &&
      !sourceController.notifierDisposed) {
    if (destination == EventCopyDestination.memory) {
      await sourceController.refreshMemory();
    } else {
      await sourceController.loadEvents(force: true);
    }
  }
  if (isCurrent()) await auth.refreshSubscriptionUsage();
  return isCurrent() ? created : null;
}
