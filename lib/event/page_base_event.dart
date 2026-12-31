import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_collapsible_search_panel.dart';
import 'package:life_pilot/event/widgets_event_date_shortcuts.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_appbar_actions.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/model_event_projection.dart';
import 'package:life_pilot/event/model_recommendation_quick_filters.dart';
import 'package:life_pilot/event/widgets_recommendation_city_picker.dart';
import 'package:life_pilot/event/widgets_recommendation_filter_tray.dart';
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
  Set<String> _selectedCities = const {};
  bool _showMap = false;
  final _filtersExpanded = ValueNotifier(false);
  final _keywordFocus = FocusNode();
  bool _hasLoaded = false; // ✅ 避免重複觸發 loadEvents()
  bool _isBackfillingCoordinates = false;
  int _coordinateBackfillOffset = 0;
  final _regions = ModelEventRegions();
  final _projection = ModelEventProjection();

  ControllerEvent get _controller => widget.controllerEvent;

  late final ControllerAppBarActions _appBarHandler;

  @override
  void dispose() {
    _keywordFocus.dispose();
    _filtersExpanded.dispose();
    _regions.clear();
    _appBarHandler.dispose();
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
      final city = context.read<ControllerPageMain>().takePendingCity(page);
      if (city != null) _selectedCities = {city};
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

  void _showCityList(Set<String> cities) {
    setState(() {
      _selectedCities = Set.unmodifiable(cities);
      _showMap = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_controller.scrollController.hasClients) {
        _controller.scrollController.jumpTo(0);
      }
    });
  }

  Widget _buildSearchPanel(
    AppLocalizations loc, {
    required Widget cityPicker,
    required Widget quickFilters,
  }) {
    return buildEventSearchPanel(
      loc: loc,
      compactDates: true,
      beforeKeywords: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [cityPicker, quickFilters],
      ),
      captureDateScope: () {
        final scope = capturePersonalDataRouteScope(widget.auth);
        return (
          changes: Listenable.merge([
            scope.changes,
            _controller,
            _filtersExpanded,
          ]),
          isCurrent: () =>
              mounted &&
              _filtersExpanded.value &&
              _controller.showSearchPanel &&
              scope.isCurrent(),
        );
      },
      showDate: _supportsDateSearch && _controller.showSearchPanel,
      filter: _controller.modelEvent.searchFilter,
      textController: _controller.searchController,
      keywordFocus: _keywordFocus,
      onChanged: _controller.updateKeywordsDebounced,
      onSubmitted: (keyword) {
        _controller.updateKeywords(keyword);
        // The suffix clear button uses null; only keyboard Search closes.
        if (keyword != null) _toggleFilters();
      },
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
                          final quick = _controller.quickFilters;
                          final ownerMatches = widget.eventPredicate;
                          final pageEvents = _projection.select(
                            events: filteredEvents,
                            predicate: quick.isActive
                                ? (event) =>
                                      quick.matches(event) &&
                                      (ownerMatches?.call(event) ?? true)
                                : ownerMatches,
                            cacheKey:
                                ownerMatches != null &&
                                    widget.eventPredicateKey == null
                                ? null
                                : (widget.eventPredicateKey, quick),
                          );
                          final regionData = _regions.select(pageEvents);
                          // A city may exist on a page that has not been fetched yet.
                          final visibleEvents = _selectedCities.isEmpty
                              ? pageEvents
                              : pageEvents
                                    .where(
                                      (event) => _selectedCities.contains(
                                        eventRegionKey(event.city),
                                      ),
                                    )
                                    .toList();
                          final canBrowseMore =
                              widget.eventPredicate == null &&
                              (_controller.hasActiveSearchFilters ||
                                  _selectedCities.isNotEmpty) &&
                              _controller.hasMoreEvents;
                          return LayoutBuilder(
                            builder: (_, constraints) => Column(
                              children: [
                                _filterSheet(
                                  loc,
                                  pageState.loading,
                                  cities: regionData.sortedRegions,
                                  maxFilterHeight: constraints.maxHeight * .5,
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
                                              onCitySelected: (city) =>
                                                  _showCityList({city}),
                                            ),
                                          )
                                        : KeyedSubtree(
                                            key: const ValueKey('list'),
                                            child: PaginationScope(
                                              value: (
                                                _selectedCities,
                                                widget.eventPredicateKey,
                                                quick,
                                              ),
                                              child: WidgetsEventList(
                                                filteredEvents: visibleEvents,
                                                scrollController: _controller
                                                    .scrollController,
                                                controllerEvent: _controller,
                                                auth: widget.auth,
                                                showPaginationWhenEmpty:
                                                    canBrowseMore,
                                                emptyState:
                                                    visibleEvents.isEmpty
                                                    ? _buildEmptyState(
                                                        loc,
                                                        canBrowseMore:
                                                            canBrowseMore,
                                                      )
                                                    : null,
                                              ),
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                ),
              ],
            ),
    );
  }

  bool get _supportsDateSearch =>
      _controller.fromTableName != TableNames.recommendPlaces;

  Widget _dateShortcuts() {
    final filter = _controller.modelEvent.searchFilter;
    return WidgetsEventDateShortcuts(
      start: filter.startDate,
      end: filter.endDate,
      customExpanded: _controller.showSearchPanel,
      onToggleCustom: _appBarHandler.toggleSearchPanel,
      onChanged: _controller.updateDateRange,
    );
  }

  Widget _filterSheet(
    AppLocalizations loc,
    bool loading, {
    required List<String> cities,
    required double maxFilterHeight,
  }) {
    final filter = _controller.modelEvent.searchFilter;
    final quick = _controller.quickFilters;
    final dates = MaterialLocalizations.of(context);
    final dateLabel = switch ((filter.startDate, filter.endDate)) {
      (final DateTime start, final DateTime end) =>
        '${dates.formatCompactDate(start)} – ${dates.formatCompactDate(end)}',
      (final DateTime start, null) =>
        '${loc.startDate}: ${dates.formatCompactDate(start)}',
      (null, final DateTime end) =>
        '${loc.endDate}: ${dates.formatCompactDate(end)}',
      _ => '',
    };
    final activeFilters = <SearchFilterChip>[
      if (_supportsDateSearch && dateLabel.isNotEmpty)
        SearchFilterChip(
          label: dateLabel,
          remove: () => _controller.updateDateRange(null, null),
          edit: () {
            if (!_controller.showSearchPanel) {
              _appBarHandler.toggleSearchPanel();
            }
            _filtersExpanded.value = true;
          },
        ),
      for (final city in _selectedCities)
        SearchFilterChip(
          label: city,
          remove: () => _showCityList({..._selectedCities}..remove(city)),
          edit: () => pickEventCities(
            context: context,
            sourceScope: inheritRouteViewScope(context, _cityScope()),
            selectedCities: _selectedCities,
            cities: {..._selectedCities, ...cities}.toList(),
            onChanged: _showCityList,
          ),
        ),
      for (final (kind, label) in [
        (RecommendationQuickFilter.free, loc.free),
        (RecommendationQuickFilter.indoor, loc.indoor),
        (RecommendationQuickFilter.outdoor, loc.outdoor),
      ])
        if (quick.includes(kind))
          SearchFilterChip(
            label: label,
            remove: () => _controller.toggleRecommendationQuickFilter(kind),
          ),
      if (quick.age != RecommendationAgeBand.any)
        SearchFilterChip(
          label: loc.recommendationAgeRange(quick.age.min!, quick.age.max!),
          remove: () =>
              _controller.selectRecommendationAge(RecommendationAgeBand.any),
        ),
      if (filter.keywords.isNotEmpty)
        SearchFilterChip(
          label: filter.keywords,
          remove: () => _controller.updateKeywords(null),
          edit: _openKeywords,
        ),
    ];
    return ListenableBuilder(
      listenable: Listenable.merge([
        _filtersExpanded,
        _controller.searchController,
      ]),
      builder: (_, _) => WidgetsCollapsibleSearchPanel(
        title: loc.recommendationSearchAndFilters,
        activeFilters: activeFilters,
        expanded: _filtersExpanded.value,
        onToggle: _toggleFilters,
        onKeywordSearch: filter.keywords.isEmpty ? _openKeywords : null,
        buildFilters: (_) => _buildFilterControls(loc, cities: cities),
        maxFilterHeight: maxFilterHeight,
        clearLabel: loc.recommendationClearDiscovery,
        collapseHeaderLabel: loc.recommendationCollapseFilters,
        collapseLabel: loc.recommendationViewResults,
        onClear:
            _selectedCities.isNotEmpty ||
                _controller.hasActiveSearchFilters ||
                _controller.searchController.text.isNotEmpty
            ? _clearDiscovery
            : null,
        showRefresh: true,
        onRefresh: loading ? null : () => _controller.loadEvents(force: true),
      ),
    );
  }

  void _toggleFilters() {
    if (_filtersExpanded.value) FocusScope.of(context).unfocus();
    _filtersExpanded.value = !_filtersExpanded.value;
  }

  void _openKeywords() {
    final current = _controller.captureDataScope();
    _filtersExpanded.value = true;
    focusEventSearchKeywords(
      _keywordFocus,
      isCurrent: () => mounted && _filtersExpanded.value && current(),
    );
  }

  RouteViewScope _cityScope({bool panelRequired = false}) {
    final current = _controller.captureDataScope();
    return (
      changes: Listenable.merge([_controller, widget.auth, _filtersExpanded]),
      isCurrent: () =>
          mounted && (!panelRequired || _filtersExpanded.value) && current(),
    );
  }

  Widget _buildFilterControls(
    AppLocalizations loc, {
    required List<String> cities,
  }) {
    return AnimatedBuilder(
      animation: _appBarHandler,
      builder: (_, _) => Column(
        children: [
          if (_supportsDateSearch) _dateShortcuts(),
          _buildSearchPanel(
            loc,
            cityPicker: WidgetsEventCityPickerButton(
              selectedCities: _selectedCities,
              cities: cities,
              captureScope: () => _cityScope(panelRequired: true),
              onChanged: _showCityList,
            ),
            quickFilters: WidgetsRecommendationFilterTray(
              filters: _controller.quickFilters,
              onToggle: _controller.toggleRecommendationQuickFilter,
              onAgeSelected: _controller.selectRecommendationAge,
            ),
          ),
        ],
      ),
    );
  }

  void _clearDiscovery() {
    if (_selectedCities.isNotEmpty) _showCityList(const {});
    _controller.clearSearchFilters();
  }

  Widget _buildEmptyState(AppLocalizations loc, {required bool canBrowseMore}) {
    final hasSearch =
        _controller.hasActiveSearchFilters || _selectedCities.isNotEmpty;
    final canClear = hasSearch || widget.onClearPredicate != null;
    return WidgetsEventEmptyState(
      message: canBrowseMore
          ? loc.recommendationLoadedNoMatches
          : canClear || widget.eventPredicate != null
          ? loc.recommendationNoMatches
          : widget.emptyText,
      onAdjust: hasSearch ? () => _filtersExpanded.value = true : null,
      onClear: canClear
          ? () {
              _clearDiscovery();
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
