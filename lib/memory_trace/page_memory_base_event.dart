import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/event/controller_appbar_actions.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/memory_trace/widgets_memory_results.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/widgets_memory_toolbar.dart';
import 'package:life_pilot/memory_trace/memory_browse_presentation.dart';
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/memory_trace/widgets_memory_search_panel.dart';

class MemoryGenericEventPage extends StatefulWidget {
  final ControllerEvent controllerEvent;
  final ControllerAuth auth;

  const MemoryGenericEventPage({
    super.key,
    required this.controllerEvent,
    required this.auth,
  });

  @override
  State<MemoryGenericEventPage> createState() => _MemoryGenericEventPageState();
}

class _MemoryGenericEventPageState extends State<MemoryGenericEventPage> {
  final _memoryBrowse = MemoryBrowsePresentation();
  late DataStorageLocation _loadedStorage;
  int? _seenCleanupRevision;
  bool _hasLoaded = false; // ✅ 避免重複觸發 loadEvents()

  ControllerEvent get _controller => widget.controllerEvent;

  late final ControllerAppBarActions _appBarHandler;

  @override
  void dispose() {
    _appBarHandler.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadedStorage = widget.auth.preferredStorage;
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
    if (mounted) {
      setState(() => _hasLoaded = true);
    } else {
      _hasLoaded = true;
    }
    await _controller.initializePage();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loc = AppLocalizations.of(context)!;
    final labels = (
      free: loc.free,
      pay: loc.pay,
      indoor: loc.indoor,
      outdoor: loc.outdoor,
    );
    if (!_hasLoaded) {
      _controller.configureMemoryBrowser(labels);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.configureMemoryBrowser(labels);
      });
    }
  }

  Future<void> _reloadAfterStorageChange() async {
    if (mounted) setState(() => _hasLoaded = false);
    await _safeLoadEvents();
  }

  Future<void> _openNewMemory(BuildContext context) {
    final scope = capturePersonalDataRouteScope(widget.auth);
    final controller = _controller;
    bool current() =>
        context.mounted &&
        identical(_controller, controller) &&
        !controller.notifierDisposed &&
        scope.isCurrent();
    return controller.memoryEditorOpening.run(
      isCurrent: current,
      open: () => openEventEditor(
        context,
        scope: (changes: scope.changes, isCurrent: current),
        builder: (_) => PageMemoryAdd(
          controllerEvent: controller,
          isCurrent: current,
          showSavedFeedback: false,
        ),
        onSaved: (saved) => showEditorSaveFeedback(
          context,
          controller.memoryEditorFeedback(saved),
          isCurrent: current,
        ),
      ),
    );
  }

  Widget _buildSearchPanel(double maxFilterHeight) {
    final controller = _controller;
    return WidgetsMemorySearchPanel(
      onToggle: _appBarHandler.toggleSearchPanel,
      maxFilterHeight: maxFilterHeight,
      cities: controller.memoryCityCounts.keys,
      selectedCities: controller.memoryCities,
      onSelectedCities: (cities) => setState(() {
        _memoryBrowse.reset();
        controller.selectMemoryCities(cities);
      }),
      onClear: controller.clearSearchFilters,
      state: controller.memorySearchPanel(() {
        final scope = capturePersonalDataRouteScope(widget.auth);
        return (
          changes: Listenable.merge([scope.changes, _appBarHandler]),
          isCurrent: () =>
              mounted &&
              identical(_controller, controller) &&
              scope.isCurrent(),
        );
      }),
    );
  }

  void _selectCity(String? city) => setState(
    () => _memoryBrowse.selectCity(city, _controller.selectMemoryCity),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final accountScope = context
        .select<ControllerAuth, (String?, DataStorageLocation, int)>(
          (auth) => (
            auth.currentAccount,
            auth.preferredStorage,
            auth.dateCleanupRevisionFor(PersonalCleanupModule.memories),
          ),
        );
    final storage = accountScope.$2;
    _memoryBrowse.bind((accountScope.$1, storage));
    final cleanupChanged =
        _seenCleanupRevision != null && _seenCleanupRevision != accountScope.$3;
    _seenCleanupRevision = accountScope.$3;
    if (storage != _loadedStorage) {
      _loadedStorage = storage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reloadAfterStorageChange();
        }
      });
    } else if (cleanupChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.refreshMemory();
      });
    }
    final loadState = context.select<ControllerEvent, (bool, bool, bool)>(
      (controller) => (
        controller.isLoadingEvents,
        controller.hasLoadEventsError,
        controller.hasLoadedEventsSuccessfully,
      ),
    );
    final usageRefreshFailed = context.select<ControllerEvent, bool>(
      (controller) => controller.memoryUsageRefreshFailed,
    );

    return Scaffold(
      appBar: WidgetsMemoryToolbar(
        onAdd: () => _openNewMemory(context),
        canAdd: !loadState.$1,
        onSearch: _appBarHandler.toggleSearchPanel,
        onRefresh: _controller.refreshMemory,
        isRefreshing: loadState.$1,
        exportState: _appBarHandler.exportState,
        onExport: () => runMemoryExport(
          context,
          storage: widget.auth.preferredStorage,
          scope: capturePersonalDataRouteScope(widget.auth),
          export: () => _appBarHandler.exportEvents(loc),
        ),
        onUpload: widget.auth.isSysAdmin
            ? () async {
                AppNavigator.showSnackBar(
                  await _appBarHandler.uploadEvents(loc),
                );
              }
            : null,
        showMap: _memoryBrowse.showMap,
        onToggleMap: () => setState(_memoryBrowse.toggleMap),
      ),
      body: LayoutBuilder(
        builder: (_, constraints) => Column(
          children: [
            const SubscriptionUsageBanner(resource: 'memory_trace'),
            if (usageRefreshFailed)
              ListTile(
                title: Text(loc.subscriptionLoadFailed),
                trailing: TextButton(
                  onPressed: _controller.retryMemoryUsage,
                  child: Text(loc.retry),
                ),
              ),
            AnimatedBuilder(
              animation: _appBarHandler,
              builder: (_, _) =>
                  Selector<
                    ControllerEvent,
                    (int, Set<String>, Map<String, int>)
                  >(
                    selector: (_, controller) => (
                      controller.filterRevision,
                      controller.memoryCities,
                      controller.memoryCityCounts,
                    ),
                    builder: (_, _, _) =>
                        _buildSearchPanel(constraints.maxHeight * .45),
                  ),
            ),
            Expanded(
              child:
                  Selector<
                    ControllerEvent,
                    (
                      List<EventItem>,
                      Map<String, int>,
                      int,
                      Set<String>,
                      bool,
                      (String, DateTime?, DateTime?),
                    )
                  >(
                    selector: (_, c) => (
                      c.memoryBrowserEvents,
                      c.memoryCityCounts,
                      c.memoryMatchCount,
                      c.memoryCities,
                      c.memoryPaging.hasMore,
                      (
                        c.modelEvent.searchFilter.keywords,
                        c.modelEvent.searchFilter.startDate,
                        c.modelEvent.searchFilter.endDate,
                      ),
                    ),
                    builder: (_, result, _) {
                      final (events, counts, total, cities, hasMore, filter) =
                          result;
                      return WidgetsMemoryResults(
                        key: ValueKey(accountScope),
                        counts: counts,
                        total: total,
                        selectedCity: cities.length == 1 ? cities.first : null,
                        onSelectedCity: _selectCity,
                        scrollScope: (accountScope, filter, cities),
                        hasSnapshot: loadState.$3,
                        loading: !_hasLoaded || loadState.$1,
                        failed: loadState.$2,
                        onRetry: _controller.refreshMemory,
                        empty: events.isEmpty && !hasMore,
                        showMap: _memoryBrowse.showMap,
                        onAdjust: () {
                          if (!_controller.showSearchPanel) {
                            _appBarHandler.toggleSearchPanel();
                          }
                        },
                        onClear:
                            cities.isNotEmpty ||
                                _controller.hasActiveSearchFilters
                            ? _controller.clearSearchFilters
                            : null,
                        onAdd: loadState.$1
                            ? null
                            : () => _openNewMemory(context),
                        list: WidgetsMemoryList(
                          filteredEvents: events,
                          auth: widget.auth,
                          controllerEvent: _controller,
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
