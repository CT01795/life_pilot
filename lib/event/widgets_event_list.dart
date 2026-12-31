import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_event_ui.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/event/widgets_event_card.dart';
import 'package:life_pilot/event/widgets_event_dialog.dart';
import 'package:life_pilot/event/widgets_event_trailing.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class WidgetsEventList extends StatelessWidget {
  final ControllerAuth auth;
  final List<EventItem> filteredEvents;
  final ScrollController scrollController;
  final ControllerEvent controllerEvent;
  final Widget? emptyState;
  final bool showPaginationWhenEmpty;

  const WidgetsEventList({
    super.key,
    required this.auth,
    required this.filteredEvents,
    required this.scrollController,
    required this.controllerEvent,
    this.emptyState,
    this.showPaginationWhenEmpty = false,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;

    final showFooter = filteredEvents.isNotEmpty || showPaginationWhenEmpty;
    final emptyRow = filteredEvents.isEmpty && emptyState != null ? 1 : 0;
    return RefreshIndicator(
      onRefresh: controllerEvent.isLoadingEvents
          ? () async {}
          : () => controllerEvent.loadEvents(force: true),
      child: ListView.builder(
        key: PageStorageKey(controllerEvent.fromTableName),
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        scrollCacheExtent: const ScrollCacheExtent.pixels(180),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: filteredEvents.length + emptyRow + (showFooter ? 1 : 0),
        addAutomaticKeepAlives: false,
        addRepaintBoundaries: true,
        addSemanticIndexes: false,
        itemBuilder: (context, index) {
          if (emptyRow == 1 && index == 0) return emptyState!;
          if (index >= filteredEvents.length) {
            return WidgetsLoadMore(
              owner: controllerEvent,
              hasMore: controllerEvent.hasMoreEvents,
              loading: controllerEvent.isLoadingMoreEvents,
              count: controllerEvent.recommendedLoadedCount,
              enabled: !controllerEvent.isLoadingEvents,
              error: controllerEvent.recommendedPageFailed ? true : null,
              scope: (
                auth.currentAccount,
                auth.preferredStorage,
                controllerEvent.fromTableName,
                controllerEvent.modelEvent.searchFilter.keywords,
                controllerEvent.modelEvent.searchFilter.startDate,
                controllerEvent.modelEvent.searchFilter.endDate,
              ),
              onLoadMore: controllerEvent.loadMoreRecommendedEvents,
            );
          }
          final eventViewModel = controllerEvent.buildViewModel(
            event: filteredEvents[index],
            loc: loc,
          );
          controllerEvent.preloadWeatherForEvent(eventViewModel);
          final copyScope = (
            changes: Listenable.merge([auth, controllerEvent]),
            isCurrent: controllerEvent.captureDataScope(),
          );

          return WidgetsEventCard(
            key: ValueKey(eventViewModel.id),
            controllerEvent: controllerEvent,
            eventViewModel: eventViewModel,
            tableName: controllerEvent.fromTableName,
            onTap: () => _showEventDialog(
              context: context,
              eventViewModel: eventViewModel,
              tableName: controllerEvent.fromTableName,
            ),
            onDelete: eventViewModel.canDelete
                ? () async {
                    await onDeletePressed(
                      context: context,
                      controller: controllerEvent,
                      event: eventViewModel.event,
                      scope: capturePersonalDataRouteScope(
                        controllerEvent.auth,
                      ),
                      closeSource: false,
                    );
                  }
                : null,
            onLike: () async {
              await controllerEvent.likeEvent(eventViewModel.event);
            },
            onDislike: () async {
              await controllerEvent.dislikeEvent(eventViewModel.event);
            },
            onAccounting: null,
            onCopy: () => copyEventToAnotherPage(
              context: context,
              event: eventViewModel.event,
              sourceController: controllerEvent,
              sourceScope: copyScope,
            ),
            onOpenLink: () => controllerEvent.onOpenLink(eventViewModel),
            onOpenMap: () => controllerEvent.onOpenMap(eventViewModel),
            trailing: widgetsEventTrailing(
              context: context,
              auth: auth,
              controllerEvent: controllerEvent,
              event: eventViewModel.event,
            ),
            showSubEvents: false,
            browse: true,
            unmarkedFilterFields: controllerEvent.quickFilters.unmarkedFields(
              eventViewModel.event,
            ),
          );
        },
      ),
    );
  }

  void _showEventDialog({
    required BuildContext context,
    required EventViewModel eventViewModel,
    required String tableName,
  }) {
    final current = controllerEvent.captureDataScope();
    showProtectedDialog<void>(
      context: context,
      scope: (
        changes: Listenable.merge([auth, controllerEvent]),
        isCurrent: current,
      ),
      builder: (_) => WidgetsEventDialog(
        controllerEvent: controllerEvent,
        eventViewModel: eventViewModel,
        tableName: tableName,
      ),
    );
  }
}
