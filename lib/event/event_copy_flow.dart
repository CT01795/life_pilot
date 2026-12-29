import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_event_copy.dart';
import 'package:life_pilot/event/model_event.dart';
import 'package:life_pilot/event/model_event_copy.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/page_event_add.dart';
import 'package:life_pilot/event/service_event.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_weather.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';
export 'package:life_pilot/event/model_event_copy.dart'
    show EventCopyDestination;

extension on EventCopyDestination {
  IconData get icon => switch (this) {
    EventCopyDestination.calendar => Icons.calendar_month_outlined,
    EventCopyDestination.memory => Icons.auto_stories_outlined,
    EventCopyDestination.recommendedEvent => Icons.event_outlined,
    EventCopyDestination.recommendedAttraction => Icons.place_outlined,
  };

  String label(AppLocalizations loc) => switch (this) {
    EventCopyDestination.calendar => loc.personalEvent,
    EventCopyDestination.memory => loc.memoryTrace,
    EventCopyDestination.recommendedEvent => loc.recommendEvent,
    EventCopyDestination.recommendedAttraction => loc.recommendPlaces,
  };

  String? hint(AppLocalizations loc) => switch (this) {
    EventCopyDestination.calendar => loc.copyCalendarDestinationHint,
    EventCopyDestination.memory => loc.copyMemoryDestinationHint,
    _ => null,
  };
}

Future<EventCopyDestination?> _showEventCopyDestinationSheet(
  BuildContext context,
  EventItem preview,
  Iterable<EventCopyDestination> destinations,
  RouteViewScope scope,
) {
  final loc = AppLocalizations.of(context)!;
  return showModalBottomSheet<EventCopyDestination>(
    context: context,
    backgroundColor: notebookPaper(context),
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => WidgetsRouteScope(
      changes: scope.changes,
      isCurrent: scope.isCurrent,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  loc.copyToPage,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                _EventCopySourceNote(preview: preview),
                const SizedBox(height: 8),
                for (final item in destinations)
                  Card(
                    color: DashboardNotebookTone.sage
                        .accent(sheetContext)
                        .withValues(alpha: .09),
                    elevation: 0,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: Icon(
                        item.icon,
                        color: DashboardNotebookTone.sage.accent(sheetContext),
                      ),
                      title: Text(item.label(loc)),
                      subtitle: switch (item.hint(loc)) {
                        final hint? => Text(hint),
                        null => null,
                      },
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        if (scope.isCurrent()) {
                          Navigator.pop(sheetContext, item);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _EventCopySourceNote extends StatelessWidget {
  const _EventCopySourceNote({required this.preview});

  final EventItem preview;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ink = DashboardNotebookTone.clay.accent(context);
    final format = DateFormat.yMMMd(loc.localeName);
    final start = preview.startDate ?? preview.endDate;
    final end = preview.endDate;
    final date = start == null
        ? loc.ledgerUndated
        : end == null || DateUtils.isSameDay(start, end)
        ? format.format(start)
        : '${format.format(start)} – ${format.format(end)}';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ink.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ink.withValues(alpha: .22)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (preview.name.trim().isNotEmpty)
              Text(preview.name, style: theme.textTheme.titleMedium),
            Text(
              '${loc.recordDate} · $date',
              style: theme.textTheme.labelLarge?.copyWith(color: ink),
            ),
            const SizedBox(height: 6),
            Text(loc.copyContentHint),
          ],
        ),
      ),
    );
  }
}

typedef EventCopyResult = ({EventCopyDestination destination, EventItem event});

Future<void> showEventCopyRefreshResult(
  BuildContext context,
  EventCopyRefresh refresh,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final loc = AppLocalizations.of(context)!;
  await refresh.run();
  if (!refresh.canRetry || messenger?.mounted != true) return;
  void showFailure() {
    if (!refresh.canRetry || messenger?.mounted != true) return;
    messenger!.showSnackBar(
      SnackBar(
        content: Text('${loc.editorSaved} · ${loc.copyRefreshPending}'),
        action: SnackBarAction(
          label: loc.retry,
          onPressed: () async {
            if (!refresh.canRetry) return;
            await refresh.run();
            showFailure();
          },
        ),
      ),
    );
  }

  showFailure();
}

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
  required EventItem preview,
  required Iterable<EventCopyDestination> destinations,
  required RouteViewScope scope,
  required Future<EventItem> Function() loadSource,
  required ({WidgetBuilder builder, VoidCallback? dispose}) Function(
    EventCopyDestination,
    EventItem,
  )
  editorFor,
}) async {
  final options = destinations.toList(growable: false);
  bool current() => context.mounted && scope.isCurrent();
  if (options.isEmpty || !current()) return null;
  final protectedScope = (changes: scope.changes, isCurrent: current);
  final destination = await _showEventCopyDestinationSheet(
    context,
    preview,
    options,
    protectedScope,
  );
  if (destination == null || !current()) return null;
  final source = await readWithProtectedRetry(
    context,
    scope: protectedScope,
    read: loadSource,
    errorTitle: (loc) => '${loc.copyToPage} · ${destination.label(loc)}',
  );
  if (source == null || !current()) return null;

  final editor = editorFor(
    destination,
    source.copyAsDraft(currentAccount: account),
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
  required RouteViewScope sourceScope,
  ControllerEvent? sourceController,
  Future<EventItem> Function()? loadSource,
}) async {
  final auth = context.read<ControllerAuth>();
  final currentAccount = auth.currentAccount ?? '';
  if (currentAccount.isEmpty) return null;

  final session = capturePersonalDataRouteScope(auth);
  final inherited = WidgetsRouteScope.maybeOf(context);
  final wasVendor = auth.isVendor;
  bool isCurrent() =>
      context.mounted &&
      session.isCurrent() &&
      auth.isVendor == wasVendor &&
      sourceScope.isCurrent() &&
      inherited?.isCurrent() != false;
  final controller = ControllerEventCopy(auth);
  final result = await runEventCopyFlow(
    context: context,
    account: currentAccount,
    preview: event,
    destinations: controller.destinations,
    scope: (
      changes: Listenable.merge([
        session.changes,
        sourceScope.changes,
        inherited?.changes,
      ]),
      isCurrent: isCurrent,
    ),
    loadSource: () async {
      final source = await (loadSource?.call() ?? Future.value(event));
      final table = sourceController?.fromTableName;
      return table == TableNames.recommendEvents ||
              table == TableNames.recommendPlaces
          ? source.recommendationCopySource()
          : source;
    },
    editorFor: (destination, template) {
      if (destination == EventCopyDestination.calendar) {
        final calendar = context.read<ControllerCalendar>();
        return (
          builder: (_) => PageCalendarAdd(
            controllerCalendar: calendar,
            templateEvent: template,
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
  final dataIsCurrent = sourceController?.captureDataScope();
  await showEventCopyRefreshResult(
    context,
    controller.afterSave(
      destination,
      source: sourceController,
      isCurrent: () => session.isCurrent() && (dataIsCurrent?.call() ?? true),
    ),
  );
  return isCurrent() ? created : null;
}
