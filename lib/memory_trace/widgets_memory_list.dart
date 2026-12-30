import 'package:life_pilot/memory_trace/model_memory_paging.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/memory_trace/widgets_memory_paging.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/accounting_account_navigation.dart';
import 'package:life_pilot/point_record/point_record_account_navigation.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/event/controller_event_ui.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/model_memory_timeline.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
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
    final pointsAllowed = context.select<ControllerPageMain?, bool>(
      canLinkPointRecord,
    );
    return WidgetsMemoryTimelineList(
      key: PageStorageKey(controllerEvent.fromTableName),
      events: filteredEvents,
      scrollController: controllerEvent.scrollController,
      footer: Selector<ControllerEvent, MemoryPaging>(
        selector: (_, c) => c.memoryPaging,
        builder: (_, state, _) => WidgetsMemoryPaging(
          state: state,
          onLoadMore: controllerEvent.loadMoreMemoryEvents,
        ),
      ),
      cardBuilder: (context, event) {
        final eventViewModel = controllerEvent.buildViewModel(
          event: event,
          loc: loc,
        );
        final current = controllerEvent.captureDataScope();
        final deviceOnly = controllerEvent.usesDeviceMemories;
        return WidgetsMemoryCard.summary(
          offline: deviceOnly,
          isCurrent: current,
          weatherScope: (changes: auth, isCurrent: current),
          weather: deviceOnly
              ? null
              : (changes: controllerEvent, read: controllerEvent.getForecast),
          eventViewModel: eventViewModel,
          onTap: () => _showEventDialog(
            context: context,
            eventViewModel: eventViewModel,
          ),
          onDelete: eventViewModel.canDelete
              ? () async {
                  await onDeletePressed(
                    context: context,
                    controller: controllerEvent,
                    event: eventViewModel.event,
                    scope: (changes: auth, isCurrent: current),
                    closeSource: false,
                  );
                }
              : null,
          onAccounting: () =>
              context.read<ControllerAccountingList>().handleAccounting(
                context: context,
                source: ModelLinkedEntryDraft.fromEvent(
                  event,
                  LinkedLedgerSourceKind.memory,
                  id: eventViewModel.id,
                ),
                sourceScope: (
                  changes: Listenable.merge([auth, controllerEvent]),
                  isCurrent: current,
                ),
              ),
          onPoints: pointsAllowed
              ? () => _openPoints(context, event, current)
              : null,
          onCopy: () => _copyMemory(
            context,
            event,
            scope: (
              changes: Listenable.merge([auth, controllerEvent]),
              isCurrent: current,
            ),
            summary: true,
          ),
          onOpenLink: deviceOnly
              ? null
              : () => controllerEvent.onOpenLink(eventViewModel),
          onOpenMap: deviceOnly
              ? null
              : () => controllerEvent.onOpenMap(eventViewModel),
          onEdit: eventViewModel.canDelete
              ? () => _editMemory(context, eventViewModel)
              : null,
        );
      },
    );
  }

  Future<void> _openPoints(
    BuildContext context,
    EventItem event,
    bool Function() isCurrent,
  ) => openAuthorizedLinkedPointRecord(
    context,
    source: ModelLinkedEntryDraft.fromEvent(
      event,
      LinkedLedgerSourceKind.memory,
    ),
    sourceScope: (
      changes: Listenable.merge([auth, controllerEvent]),
      isCurrent: () => isCurrent() && auth.currentAccount != null,
    ),
  );

  Future<void> _editMemory(
    BuildContext context,
    EventViewModel model, {
    EventItem? detail,
    bool closeDetails = false,
  }) async {
    final active = controllerEvent.captureDataScope();
    bool current() => context.mounted && active();
    final changes = Listenable.merge([auth, controllerEvent]);
    await controllerEvent.memoryEditorOpening.run(
      isCurrent: current,
      open: () async {
        final event =
            detail ??
            await readWithProtectedRetry(
              context,
              scope: (changes: changes, isCurrent: current),
              read: () => controllerEvent.readEditableMemory(model.id),
            );
        if (event == null || !current()) return;
        bool canEdit() =>
            current() &&
            !controllerEvent.notifierDisposed &&
            model.canDelete &&
            controllerEvent.canDelete(
              account: event.account ?? '',
              isApproved: event.isApproved,
            );
        await openEventEditor(
          context,
          builder: (_) => PageMemoryAdd(
            controllerEvent: controllerEvent,
            existingEvent: event.copyWith(),
            isCurrent: canEdit,
            showSavedFeedback: false,
          ),
          scope: (changes: changes, isCurrent: canEdit),
          onSaved: (saved) => showEditorSaveFeedback(
            context,
            controllerEvent.memoryEditorFeedback(saved, originalId: event.id),
            isCurrent: () =>
                active() &&
                controllerEvent.canDelete(
                  account: event.account ?? '',
                  isApproved: event.isApproved,
                ),
          ),
          closeSource: closeDetails ? () => Navigator.of(context).pop() : null,
        );
      },
    );
  }

  Future<EventItem?> _copyMemory(
    BuildContext context,
    EventItem event, {
    required RouteViewScope scope,
    bool summary = false,
  }) async {
    try {
      return await copyEventToAnotherPage(
        context: context,
        event: event,
        sourceController: controllerEvent,
        sourceScope: scope,
        loadSource: summary
            ? () => controllerEvent.readMemoryDetail(event.id)
            : null,
      );
    } catch (_) {
      if (context.mounted && scope.isCurrent()) {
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
    final current = controllerEvent.captureDataScope();
    showMemoryDetails(
      context: context,
      opening: controllerEvent.memoryDetailOpening,
      scope: (changes: auth, isCurrent: current),
      preview: eventViewModel,
      read: () => controllerEvent.readMemoryDetail(eventViewModel.id),
      builder: (dialog, event) => Selector<ControllerPageMain?, bool>(
        selector: (_, controller) => canLinkPointRecord(controller),
        builder: (_, pointsAllowed, _) {
          final eventViewModel = controllerEvent.buildViewModel(
            event: event,
            loc: AppLocalizations.of(dialog)!,
          );
          bool canModify() => current() && eventViewModel.canDelete;
          final deviceOnly = controllerEvent.usesDeviceMemories;
          return WidgetsMemoryDialog(
            offline: deviceOnly,
            weather: deviceOnly
                ? null
                : (changes: controllerEvent, read: controllerEvent.getForecast),
            eventViewModel: eventViewModel,
            onOpenLink: deviceOnly
                ? null
                : () async =>
                      current() &&
                      await controllerEvent.onOpenLink(eventViewModel),
            onOpenSubLink: deviceOnly
                ? null
                : (sub) {
                    if (current()) controllerEvent.onOpenLink(sub);
                  },
            onOpenMap: deviceOnly
                ? null
                : () async =>
                      current() &&
                      await controllerEvent.onOpenMap(eventViewModel),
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
                      scope: (changes: auth, isCurrent: current),
                    );
                  }
                : null,
            onCopy: () => copyFromEventDetails(
              dialog,
              () => _copyMemory(
                dialog,
                event,
                scope: (
                  changes: Listenable.merge([auth, controllerEvent]),
                  isCurrent: current,
                ),
              ),
            ),
            onAccounting: () =>
                context.read<ControllerAccountingList>().handleAccounting(
                  context: dialog,
                  source: ModelLinkedEntryDraft.fromEvent(
                    event,
                    LinkedLedgerSourceKind.memory,
                    id: eventViewModel.id,
                  ),
                  sourceScope: (
                    changes: Listenable.merge([auth, controllerEvent]),
                    isCurrent: current,
                  ),
                ),
            onPoints: pointsAllowed
                ? () => _openPoints(dialog, event, current)
                : null,
          );
        },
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
    final lilac = DashboardNotebookTone.lilac.accent(context);
    final paper = notebookPaper(context);
    final text = Theme.of(context).textTheme;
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
                  color: Color.alphaBlend(lilac.withValues(alpha: .12), paper),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_stories_outlined, color: lilac),
                    Gaps.w8,
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              dateFormats.month.format(header.date),
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            loc.memoryCountForMonth(
                              timelineCounts.countForMonth(
                                header.date,
                                fallback: 1,
                              ),
                            ),
                            style: text.labelMedium?.copyWith(color: lilac),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            if (header != null && header.day)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 2),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        dateFormats.day.format(header.date),
                        style: text.titleSmall?.copyWith(
                          color: lilac,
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
                        color: lilac.withValues(alpha: .11),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        loc.memoryCountForDay(
                          timelineCounts.countForDay(header.date, fallback: 1),
                        ),
                        style: text.labelMedium?.copyWith(
                          color: lilac,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Stack(
              children: [
                PositionedDirectional(
                  start: 14,
                  top: 0,
                  bottom: 0,
                  child: SizedBox(
                    width: 2,
                    child: ColoredBox(color: lilac.withValues(alpha: .24)),
                  ),
                ),
                PositionedDirectional(
                  start: 10,
                  top: 24,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: lilac,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 22, end: 4),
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
    final clay = DashboardNotebookTone.clay.accent(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          clay.withValues(alpha: .10),
          notebookPaper(context),
        ),
        border: Border.all(color: clay.withValues(alpha: .22)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.photo_album_outlined, color: clay),
          Gaps.w8,
          Expanded(
            child: Text(
              loc.memoryJourneySummary(memoryCount, dayCount, cityCount),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: clay,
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
