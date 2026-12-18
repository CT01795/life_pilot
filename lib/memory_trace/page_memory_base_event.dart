import 'package:flutter/material.dart';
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
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/app_navigator.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';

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
  bool _showMap = false;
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
        builder: (_) =>
            PageMemoryAdd(controllerEvent: controller, isCurrent: current),
        onSaved: (_) => controller.refreshMemory(),
      ),
    );
  }

  void _showCityList(String? city) {
    setState(() => _showMap = false);
    _controller.selectMemoryCity(city);
  }

  Widget _buildSearchPanel(AppLocalizations loc) {
    if (!widget.controllerEvent.showSearchPanel) {
      return const SizedBox.shrink();
    }

    return buildEventSearchPanel(
      loc: loc,
      captureDateScope: () {
        final controller = _controller;
        final scope = capturePersonalDataRouteScope(widget.auth);
        return (
          changes: Listenable.merge([
            scope.changes,
            controller,
            _appBarHandler,
          ]),
          isCurrent: () =>
              mounted &&
              !controller.notifierDisposed &&
              identical(_controller, controller) &&
              controller.showSearchPanel &&
              scope.isCurrent(),
        );
      },
      showDate: true,
      filter: _controller.modelEvent.searchFilter,
      textController: _controller.searchController,
      onChanged: _controller.updateKeywordsDebounced,
      onSubmitted: _controller.updateKeywords,
      onRemoveTag: _controller.removeKeywordTag,
      onStart: _controller.updateStartDate,
      onEnd: _controller.updateEndDate,
    );
  }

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
        showMap: _showMap,
        onToggleMap: () => setState(() => _showMap = !_showMap),
      ),
      body: Column(
        children: [
          const SubscriptionUsageBanner(resource: 'memory_trace'),
          if (context.select<ControllerEvent, bool>(
            (controller) => controller.memoryUsageRefreshFailed,
          ))
            ListTile(
              title: Text(loc.subscriptionLoadFailed),
              trailing: TextButton(
                onPressed: _controller.retryMemoryUsage,
                child: Text(loc.retry),
              ),
            ),
          AnimatedBuilder(
            animation: _appBarHandler,
            builder: (_, _) => Selector<ControllerEvent, int>(
              selector: (_, controller) => controller.filterRevision,
              builder: (_, _, _) => _buildSearchPanel(loc),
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
                    String?,
                    bool,
                    (String, DateTime?, DateTime?),
                  )
                >(
                  selector: (_, c) => (
                    c.memoryBrowserEvents,
                    c.memoryCityCounts,
                    c.memoryMatchCount,
                    c.memoryCity,
                    c.memoryPaging.hasMore,
                    (
                      c.modelEvent.searchFilter.keywords,
                      c.modelEvent.searchFilter.startDate,
                      c.modelEvent.searchFilter.endDate,
                    ),
                  ),
                  builder: (_, result, _) {
                    final (events, counts, total, city, hasMore, filter) =
                        result;
                    return WidgetsMemoryResults(
                      key: ValueKey(accountScope),
                      counts: counts,
                      total: total,
                      selectedCity: city,
                      onSelectedCity: _showCityList,
                      scrollScope: (accountScope, filter, city),
                      hasSnapshot: loadState.$3,
                      loading: !_hasLoaded || loadState.$1,
                      failed: loadState.$2,
                      onRetry: _controller.refreshMemory,
                      empty: events.isEmpty && !hasMore,
                      showMap: _showMap,
                      onClear:
                          city != null || _controller.hasActiveSearchFilters
                          ? _controller.clearSearchFilters
                          : null,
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
    );
  }
}
