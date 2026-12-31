import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/event/controller_appbar_actions.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_projection.dart';
import 'package:life_pilot/event/model_event_regions.dart';
import 'package:life_pilot/event/widgets_public_event_refresh_results.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/event/widgets_event_map.dart' show WidgetsEventMap;
import 'package:life_pilot/event/widgets_event_empty_state.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';

import '../utils/widgets/widgets_appbar.dart';
import 'package:life_pilot/event/widgets_event_list.dart';

class GenericEventPage extends StatefulWidget {
  final ControllerEvent controllerEvent;
  final String emptyText;
  final ControllerAuth auth;
  final WidgetBuilder headerBuilder;
  final Widget? contentHeader;
  final bool Function(EventItem event)? eventPredicate;
  final Object? eventPredicateKey;
  final VoidCallback? onClearPredicate;
  final bool autoRefreshPublicEvents;

  const GenericEventPage({
    super.key,
    required this.controllerEvent,
    required this.emptyText,
    required this.auth,
    required this.headerBuilder,
    this.contentHeader,
    this.eventPredicate,
    this.eventPredicateKey,
    this.onClearPredicate,
    this.autoRefreshPublicEvents = false,
  });

  @override
  State<GenericEventPage> createState() => _GenericEventPageState();
}

class _GenericEventPageState extends State<GenericEventPage> {
  String? _selectedCity;
  bool _showMap = false;
  final ScrollController _cityScrollController = ScrollController();
  bool _hasLoaded = false; // ✅ 避免重複觸發 loadEvents()
  bool _isBackfillingCoordinates = false;
  int _coordinateBackfillOffset = 0;
  final _regions = ModelEventRegions();
  final _projection = ModelEventProjection();

  ControllerEvent get _controller => widget.controllerEvent;

  late final ControllerAppBarActions _appBarHandler;

  @override
  void dispose() {
    _regions.clear();
    _appBarHandler.dispose();
    _cityScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final page =
        widget.controllerEvent.fromTableName == TableNames.recommendPlaces
        ? PageType.recommendPlaces
        : widget.controllerEvent.fromTableName == TableNames.recommendEvents
        ? PageType.recommendEvent
        : null;
    if (page != null) {
      _selectedCity = context.read<ControllerPageMain>().takePendingCity(page);
    }
    _appBarHandler = ControllerAppBarActions(
      auth: widget.auth,
      modelEvent: widget.controllerEvent.modelEvent, // 使用頁面同一個 model
      serviceEvent: widget.controllerEvent.serviceEvent, // 使用頁面同一個 controller
      exportService: context.read<ServiceExportPlatform>(),
      excelService: context.read<ServiceExportExcel>(),
      tableName: widget.controllerEvent.fromTableName,
      refreshAfterImport: () => _controller.loadEvents(force: true),
    );

    // ✅ 只在第一次建立時執行
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _safeLoadEvents();
    });
  }

  Future<void> _safeLoadEvents() async {
    if (_hasLoaded) return;
    _hasLoaded = true;
    await _controller.initializePage(
      autoRefreshPublicEvents: widget.autoRefreshPublicEvents,
    );
  }

  void _showCityList(String? city) {
    setState(() {
      _selectedCity = city;
      _showMap = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_cityScrollController.hasClients) {
        _cityScrollController.jumpTo(0);
      }
      if (_controller.scrollController.hasClients) {
        _controller.scrollController.jumpTo(0);
      }
    });
  }

  Widget _buildSearchPanel(AppLocalizations loc) {
    if (!_controller.showSearchPanel) {
      return const SizedBox.shrink();
    }

    return buildEventSearchPanel(
      loc: loc,
      captureDateScope: () {
        final scope = capturePersonalDataRouteScope(widget.auth);
        return (
          changes: Listenable.merge([scope.changes, _controller]),
          isCurrent: () =>
              mounted && _controller.showSearchPanel && scope.isCurrent(),
        );
      },
      showDate: _controller.fromTableName != TableNames.recommendPlaces,
      filter: _controller.modelEvent.searchFilter,
      textController: _controller.searchController,
      onChanged: _controller.updateKeywordsDebounced,
      onSubmitted: _controller.updateKeywords,
      onRemoveTag: _controller.removeKeywordTag,
      onStart: _controller.updateStartDate,
      onEnd: _controller.updateEndDate,
    );
  }

  bool get _supportsCoordinateBackfill =>
      _controller.fromTableName == TableNames.recommendEvents ||
      _controller.fromTableName == TableNames.recommendPlaces;

  Future<void> _backfillMapCoordinates(AppLocalizations loc) async {
    if (_isBackfillingCoordinates) return;
    setState(() => _isBackfillingCoordinates = true);
    try {
      final result = await _controller.serviceEvent.backfillMapCoordinates(
        tableName: _controller.fromTableName,
        offset: _coordinateBackfillOffset,
      );
      _coordinateBackfillOffset = result.nextOffset;
      if (!mounted) return;
      AppNavigator.showSnackBar(
        loc.mapCoordinateBackfillResult(
          result.saved,
          result.remaining,
          result.coveragePercent.toStringAsFixed(2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      AppNavigator.showSnackBar(loc.mapCoordinateBackfillFailed);
    } finally {
      if (mounted) setState(() => _isBackfillingCoordinates = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final pageState = context
        .select<
          ControllerEvent,
          ({
            bool loading,
            bool error,
            bool canRefresh,
            bool refreshing,
            bool running,
            bool hasRefreshResults,
          })
        >(
          (controller) => (
            loading: controller.isLoadingEvents,
            error: controller.hasLoadEventsError,
            canRefresh: controller.canRefreshPublicEvents,
            refreshing: controller.isRefreshingPublicEvents,
            running: controller.publicEventsRefreshRunning,
            hasRefreshResults:
                controller.lastPublicEventRefreshSummary.hasAttempts,
          ),
        );

    return Scaffold(
      appBar: widgetsWhiteAppBar(
        titleWidget: widget.headerBuilder(context),
        enableUpload: widget.auth.isSysAdmin,
        showSearchAction: false,
        onRefresh: pageState.canRefresh
            ? () async {
                final succeeded = await _controller.refreshPublicEvents();
                if (!context.mounted) return;
                final summary = _controller.publicEventRefreshFeedback;
                final isRunning = _controller.publicEventsRefreshRunning;
                AppNavigator.showSnackBar(
                  isRunning
                      ? loc.eventRefreshRunning
                      : summary.hasAttempts
                      ? succeeded
                            ? loc.eventRefreshSucceededSummary(
                                summary.successful,
                                summary.attempted,
                                summary.failed,
                              )
                            : loc.eventRefreshFailedSummary(
                                summary.successful,
                                summary.attempted,
                                summary.failed,
                              )
                      : succeeded
                      ? loc.eventRefreshSucceeded
                      : loc.eventRefreshFailed,
                );
              }
            : null,
        isRefreshing: pageState.refreshing,
        showMap: _showMap,
        onToggleMap: () => setState(() => _showMap = !_showMap),
        extraMenuActions: [
          if (pageState.hasRefreshResults && widget.auth.isSysAdmin)
            AppBarMenuAction(
              icon: Icons.fact_check_outlined,
              label: loc.eventRefreshSourceResults,
              onPressed: () async {
                final data = _controller.captureDataScope();
                final summary = _controller.lastPublicEventRefreshSummary;
                final scope = inheritRouteViewScope(context, (
                  changes: Listenable.merge([_controller, widget.auth]),
                  isCurrent: () => data() && widget.auth.isSysAdmin,
                ));
                await runWithSourceRouteScope(
                  context,
                  scope,
                  (scope) =>
                      showPublicEventRefreshResults(context, scope, summary),
                );
              },
            ),
          if (widget.auth.isSysAdmin && _supportsCoordinateBackfill)
            AppBarMenuAction(
              icon: Icons.add_location_alt_outlined,
              label: loc.mapCoordinateBackfill,
              isLoading: _isBackfillingCoordinates,
              onPressed: _isBackfillingCoordinates
                  ? null
                  : () => _backfillMapCoordinates(loc),
            ),
        ],
        handler: _appBarHandler,
        loc: loc,
      ),
      body:
          (!_hasLoaded ||
              (pageState.loading && !_controller.hasLoadedEventsSuccessfully))
          ? const Center(child: CircularProgressIndicator())
          : pageState.error && !_controller.hasLoadedEventsSuccessfully
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(loc.dashboardLoadFailed),
                  Gaps.h16,
                  FilledButton.icon(
                    onPressed: () => _controller.loadEvents(force: true),
                    icon: const Icon(Icons.refresh),
                    label: Text(loc.retry),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                if (widget.contentHeader != null) widget.contentHeader!,
                if (pageState.loading) const LinearProgressIndicator(),
                if (pageState.error) _buildBackgroundLoadError(loc),
                Expanded(
                  // ✅ 讓 ListView 可以使用剩餘高度
                  child:
                      Selector<
                        ControllerEvent,
                        (List<EventItem>, bool, bool, bool, bool, int, int)
                      >(
                        selector: (_, c) => (
                          c.getFilteredEvents(loc),
                          c.hasMoreEvents,
                          c.isLoadingMoreEvents,
                          c.recommendedPageFailed,
                          c.isLoadingEvents,
                          c.filterRevision,
                          c.recommendedLoadedCount,
                        ),
                        builder: (_, state, _) {
                          final filteredEvents = state.$1;
                          final pageEvents = _projection.select(
                            events: filteredEvents,
                            predicate: widget.eventPredicate,
                            cacheKey: widget.eventPredicateKey,
                          );
                          final regionData = _regions.select(pageEvents);
                          final cityCounts = regionData.counts;
                          // A city may exist on a page that has not been fetched yet.
                          final effectiveCity = _selectedCity;
                          final displayedCities = regionData.regionsWithFirst(
                            effectiveCity,
                          );
                          final visibleEvents = effectiveCity == null
                              ? pageEvents
                              : regionData.eventsFor(effectiveCity);
                          return Column(
                            children: [
                              _filterSheet(
                                loc,
                                pageState.loading,
                                cities: displayedCities.isEmpty
                                    ? null
                                    : SizedBox(
                                        height: kIsWeb ? 58 : 54,
                                        child: _buildCityScroller(
                                          children: [
                                            _cityChip(
                                              label:
                                                  '${loc.allCities} (${pageEvents.length})',
                                              selected: effectiveCity == null,
                                              onSelected: () =>
                                                  _showCityList(null),
                                            ),
                                            ...displayedCities.map(
                                              (city) => _cityChip(
                                                label:
                                                    '$city (${cityCounts[city] ?? 0})',
                                                selected: effectiveCity == city,
                                                onSelected: () =>
                                                    _showCityList(city),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 180),
                                  switchInCurve: Curves.easeOut,
                                  switchOutCurve: Curves.easeOut,
                                  child: _showMap && visibleEvents.isNotEmpty
                                      ? KeyedSubtree(
                                          key: const ValueKey('map'),
                                          child: WidgetsEventMap(
                                            counts: regionData.counts,
                                            onCitySelected: _showCityList,
                                          ),
                                        )
                                      : KeyedSubtree(
                                          key: const ValueKey('list'),
                                          child: PaginationScope(
                                            value: (
                                              _selectedCity,
                                              widget.eventPredicateKey,
                                            ),
                                            child: WidgetsEventList(
                                              filteredEvents: visibleEvents,
                                              scrollController:
                                                  _controller.scrollController,
                                              controllerEvent: _controller,
                                              auth: widget.auth,
                                              emptyState: visibleEvents.isEmpty
                                                  ? _buildEmptyState(loc)
                                                  : null,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                ),
              ],
            ),
    );
  }

  Widget _buildCityScroller({required List<Widget> children}) {
    final cityList = ListView(
      controller: _cityScrollController,
      padding: kIsWeb
          ? const EdgeInsets.fromLTRB(12, 6, 12, 12)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      scrollDirection: Axis.horizontal,
      children: children,
    );
    if (!kIsWeb) return cityList;
    return Scrollbar(
      controller: _cityScrollController,
      thumbVisibility: true,
      interactive: true,
      scrollbarOrientation: ScrollbarOrientation.bottom,
      child: cityList,
    );
  }

  Widget _cityChip({
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    final chrome = NotebookChrome.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onSelected(),
        avatar: selected ? const Icon(Icons.place_rounded, size: 16) : null,
        label: Text(label),
        showCheckmark: false,
        selectedColor: chrome.selected,
        side: BorderSide(
          color: selected
              ? chrome.selectedInk.withValues(alpha: .5)
              : chrome.line,
        ),
        labelStyle: TextStyle(
          color: selected ? chrome.selectedInk : chrome.mutedInk,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }

  Widget _filterSheet(
    AppLocalizations loc,
    bool loading, {
    required Widget? cities,
  }) {
    final chrome = NotebookChrome.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      color: notebookPaper(context),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: chrome.line),
      ),
      child: AnimatedBuilder(
        animation: _appBarHandler,
        builder: (_, _) => Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.manage_search_rounded,
                      color: chrome.selectedInk,
                    ),
                    title: Text(loc.search),
                    trailing: Icon(
                      _controller.showSearchPanel
                          ? Icons.expand_less
                          : Icons.expand_more,
                    ),
                    onTap: _appBarHandler.toggleSearchPanel,
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(
                    context,
                  ).refreshIndicatorSemanticLabel,
                  onPressed: loading
                      ? null
                      : () => _controller.loadEvents(force: true),
                  icon: const Icon(Icons.refresh_rounded),
                ),
                const SizedBox(width: 6),
              ],
            ),
            _buildSearchPanel(loc),
            ?cities,
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppLocalizations loc) {
    final canClear =
        _controller.hasActiveSearchFilters ||
        _selectedCity != null ||
        widget.onClearPredicate != null;
    return WidgetsEventEmptyState(
      message: canClear || widget.eventPredicate != null
          ? loc.recommendationNoMatches
          : widget.emptyText,
      onClear: canClear
          ? () {
              if (_selectedCity != null) _showCityList(null);
              if (_controller.hasActiveSearchFilters) {
                _controller.clearSearchFilters();
              }
              widget.onClearPredicate?.call();
            }
          : null,
    );
  }

  Widget _buildBackgroundLoadError(AppLocalizations loc) {
    return Material(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.cloud_off_outlined),
        title: Text(loc.editorSavedRefreshFailed),
        trailing: IconButton(
          tooltip: loc.retry,
          onPressed: () => _controller.loadEvents(force: true),
          icon: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}
