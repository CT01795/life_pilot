import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/accounting_account_navigation.dart';
import 'package:life_pilot/point_record/point_record_account_navigation.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event_ui.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/model_memory_timeline.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:provider/provider.dart';

class WidgetsMemoryList extends StatelessWidget {
  final ControllerAuth auth;
  final List<EventItem> filteredEvents;
  final ControllerEvent controllerEvent;

  const WidgetsMemoryList({
    super.key,
    required this.auth,
    required this.filteredEvents,
    required this.controllerEvent,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return WidgetsMemoryTimelineList(
      key: PageStorageKey(controllerEvent.fromTableName),
      events: filteredEvents,
      scrollController: controllerEvent.scrollController,
      footer: Selector<ControllerEvent, (bool, bool, bool, Object?)>(
        selector: (_, c) => (
          c.hasMoreMemory,
          c.isLoadingMoreMemory,
          !c.isLoadingEvents && !c.hasLoadEventsError,
          c.memoryLoadMoreError,
        ),
        builder: (_, state, _) => WidgetsLoadMore(
          owner: controllerEvent,
          hasMore: state.$1,
          loading: state.$2,
          enabled: state.$3,
          error: state.$4,
          count: filteredEvents.length,
          scope: (
            auth.currentAccount,
            auth.preferredStorage,
            controllerEvent.fromTableName,
            controllerEvent.memoryCity,
            controllerEvent.modelEvent.searchFilter.keywords,
            controllerEvent.modelEvent.searchFilter.startDate,
            controllerEvent.modelEvent.searchFilter.endDate,
          ),
          onLoadMore: controllerEvent.loadMoreMemoryEvents,
        ),
      ),
      cardBuilder: (context, event) {
        final eventViewModel = controllerEvent.buildViewModel(
          event: event,
          loc: loc,
        );
        final current = _captureScope();
        VoidCallback scoped(VoidCallback action) => () {
          if (current()) action();
        };
        return WidgetsMemoryCard(
          key: ValueKey(eventViewModel.id),
          weather: (
            changes: controllerEvent,
            read: controllerEvent.getForecast,
          ),
          eventViewModel: eventViewModel,
          onTap: scoped(
            () => _showEventDialog(
              context: context,
              eventViewModel: eventViewModel,
            ),
          ),
          onDelete: eventViewModel.canDelete
              ? scoped(() async {
                  await onDeletePressed(
                    context: context,
                    controller: controllerEvent,
                    event: eventViewModel.event,
                    loc: loc,
                    isCurrent: current,
                    closeSource: false,
                  );
                })
              : null,
          onAccounting: scoped(
            () => context.read<ControllerAccountingList>().handleAccounting(
              context: context,
              eventId: eventViewModel.id,
              eventName: event.name,
            ),
          ),
          onPoints: scoped(
            () => context.read<ControllerPointRecordList>().handlePointRecord(
              context: context,
              eventId: eventViewModel.id,
              eventName: event.name,
            ),
          ),
          onCopy: scoped(() => _copyMemory(context, event, summary: true)),
          onOpenLink: scoped(() => controllerEvent.onOpenLink(eventViewModel)),
          onOpenMap: scoped(() => controllerEvent.onOpenMap(eventViewModel)),
          onEdit: eventViewModel.canDelete
              ? scoped(() => _editMemory(context, eventViewModel))
              : null,
          showSubEvents: false,
        );
      },
    );
  }

  bool Function() _captureScope() {
    final scope = (
      auth.currentAccount,
      auth.preferredStorage,
      auth.personalDataRevision,
    );
    return () =>
        !auth.notifierDisposed &&
        (
              auth.currentAccount,
              auth.preferredStorage,
              auth.personalDataRevision,
            ) ==
            scope;
  }

  Future<void> _editMemory(
    BuildContext context,
    EventViewModel model, {
    EventItem? detail,
    bool closeDetails = false,
  }) async {
    final active = _captureScope();
    bool current() => context.mounted && active();
    final EventItem event;
    try {
      event = detail ?? await controllerEvent.readEditableMemory(model.id);
    } catch (_) {
      if (current()) _detailReadFailed(context);
      return;
    }
    if (!current()) return;
    await openEventEditor(
      context,
      builder: (_) => WidgetsRouteScope(
        changes: auth,
        isCurrent: current,
        child: PageMemoryAdd(
          controllerEvent: controllerEvent,
          existingEvent: event.copyWith(),
          isCurrent: current,
        ),
      ),
      isCurrent: () =>
          current() &&
          model.canDelete &&
          controllerEvent.canDelete(
            account: event.account ?? '',
            isApproved: event.isApproved,
          ),
      onSaved: (saved) =>
          controllerEvent.onEditEvent(event: event, updatedEvent: saved),
      closeSource: closeDetails ? () => Navigator.of(context).pop() : null,
    );
  }

  Future<EventItem?> _copyMemory(
    BuildContext context,
    EventItem event, {
    bool summary = false,
  }) async {
    final scope = (
      auth.currentAccount,
      auth.preferredStorage,
      auth.personalDataRevision,
    );
    try {
      return await copyEventToAnotherPage(
        context: context,
        event: event,
        sourceTableName: controllerEvent.fromTableName,
        sourceController: controllerEvent,
        loadSource: summary
            ? () => controllerEvent.readMemoryDetail(event.id)
            : null,
      );
    } catch (_) {
      if (context.mounted &&
          (
                auth.currentAccount,
                auth.preferredStorage,
                auth.personalDataRevision,
              ) ==
              scope) {
        _detailReadFailed(context);
      }
      return null;
    }
  }

  void _detailReadFailed(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
  }

  void _showEventDialog({
    required BuildContext context,
    required EventViewModel eventViewModel,
  }) {
    final current = _captureScope();
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color.fromARGB(200, 128, 128, 128),
      builder: (dialog) => WidgetsRouteScope(
        changes: auth,
        isCurrent: current,
        child: WidgetsMemoryDetailLoader<EventItem>(
          read: () => controllerEvent.readMemoryDetail(eventViewModel.id),
          builder: (event) {
            final eventViewModel = controllerEvent.buildViewModel(
              event: event,
              loc: AppLocalizations.of(dialog)!,
            );
            bool canModify() => current() && eventViewModel.canDelete;
            return WidgetsMemoryDialog(
              weather: (
                changes: controllerEvent,
                read: controllerEvent.getForecast,
              ),
              eventViewModel: eventViewModel,
              onOpenLink: () {
                if (current()) controllerEvent.onOpenLink(eventViewModel);
              },
              onOpenSubLink: (sub) {
                if (current()) controllerEvent.onOpenLink(sub);
              },
              onOpenMap: () {
                if (current()) controllerEvent.onOpenMap(eventViewModel);
              },
              onEdit: canModify()
                  ? () {
                      if (!canModify()) return;
                      _editMemory(
                        dialog,
                        eventViewModel,
                        detail: event,
                        closeDetails: true,
                      );
                    }
                  : null,
              onDelete: canModify()
                  ? () {
                      if (!canModify()) return;
                      onDeletePressed(
                        context: dialog,
                        controller: controllerEvent,
                        event: eventViewModel.event,
                        loc: AppLocalizations.of(dialog)!,
                        isCurrent: current,
                      );
                    }
                  : null,
              onCopy: () => copyFromEventDetails(
                dialog,
                () => _copyMemory(context, event),
              ),
              onAccounting: () =>
                  context.read<ControllerAccountingList>().handleAccounting(
                    context: context,
                    eventId: eventViewModel.id,
                    eventName: event.name,
                  ),
              onPoints: () =>
                  context.read<ControllerPointRecordList>().handlePointRecord(
                    context: context,
                    eventId: eventViewModel.id,
                    eventName: event.name,
                  ),
            );
          },
        ),
      ),
    );
  }
}

/// The same timeline, date grouping and count display for any data source.
class WidgetsMemoryTimelineList extends StatelessWidget {
  const WidgetsMemoryTimelineList({
    required this.events,
    required this.cardBuilder,
    this.scrollController,
    this.footer,
    super.key,
  });

  static final Map<String, _MemoryDateFormats> _dateFormatsCache = {};
  final List<EventItem> events;
  final Widget Function(BuildContext context, EventItem event) cardBuilder;
  final ScrollController? scrollController;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final timelineCounts = ModelMemoryTimeline.forSnapshot(events);
    final dateFormats = _dateFormatsCache.putIfAbsent(
      loc.localeName,
      () => _MemoryDateFormats(loc.localeName),
    );
    return ListView.builder(
      controller: scrollController,
      scrollCacheExtent: const ScrollCacheExtent.pixels(180),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: events.length + (footer == null ? 0 : 1),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      addSemanticIndexes: false,
      itemBuilder: (context, index) {
        if (index == events.length) return footer!;
        final header = timelineCounts.headerAt(index);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index == 0)
              _MemoryJourneySummary(
                memoryCount: timelineCounts.memoryCount,
                dayCount: timelineCounts.dayCount,
                cityCount: timelineCounts.cityCount,
              ),
            if (header != null && header.month)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 20, 12, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_stories_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    Gaps.w8,
                    Expanded(
                      child: Text(
                        dateFormats.month.format(header.date),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text(
                      loc.memoryCountForMonth(
                        timelineCounts.countForMonth(header.date, fallback: 1),
                      ),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            if (header != null && header.day)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        dateFormats.day.format(header.date),
                        style: const TextStyle(
                          color: Color(0xFF6D4876),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE0F0),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        loc.memoryCountForDay(
                          timelineCounts.countForDay(header.date, fallback: 1),
                        ),
                        style: const TextStyle(
                          color: Color(0xFF6D4876),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Stack(
              children: [
                const Positioned(
                  left: 18,
                  top: 0,
                  bottom: 0,
                  child: SizedBox(
                    width: 2,
                    child: ColoredBox(color: Color(0xFFE1CDE6)),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 28,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFF9B67A7),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0x337E5787), blurRadius: 5),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 38),
                  child: cardBuilder(context, events[index]),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MemoryJourneySummary extends StatelessWidget {
  const _MemoryJourneySummary({
    required this.memoryCount,
    required this.dayCount,
    required this.cityCount,
  });

  final int memoryCount;
  final int dayCount;
  final int cityCount;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.route_outlined, color: colors.onSecondaryContainer),
          Gaps.w8,
          Expanded(
            child: Text(
              loc.memoryJourneySummary(memoryCount, dayCount, cityCount),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryDateFormats {
  _MemoryDateFormats(String locale)
    : month = DateFormat.yMMMM(locale),
      day = DateFormat.yMMMMd(locale);

  final DateFormat month;
  final DateFormat day;
}
