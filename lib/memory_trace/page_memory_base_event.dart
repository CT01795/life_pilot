import 'package:flutter/material.dart';
import 'package:life_pilot/event/controller_appbar_actions.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/memory_trace/widgets_memory_filters.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/widgets_memory_scroll_scope.dart';
import 'package:life_pilot/event/widgets_event_map.dart' show WidgetsEventMap;
import 'package:life_pilot/utils/service/export/service_export_excel.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';

import '../utils/widgets/widgets_appbar.dart';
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
      refreshAfterImport: () =>
          _controller.loadEvents(isGetPublicEvents: false, force: true),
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

  Future<void> _onAddPressed(BuildContext context) async {
    final newEvent = await Navigator.of(context).push<EventItem?>(
      MaterialPageRoute(
        builder: (_) => PageMemoryAdd(controllerEvent: _controller),
      ),
    );

    if (newEvent != null) {
      await widget.auth.refreshSubscriptionUsage();
      await _controller.loadEvents(isGetPublicEvents: false, force: true);
    }
  }

  void _showCityList(String? city) {
    setState(() => _showMap = false);
    _controller.selectMemoryCity(city);
  }

  Widget _buildSearchPanel(AppLocalizations loc, BuildContext context) {
    if (!widget.controllerEvent.showSearchPanel) {
      return const SizedBox.shrink();
    }

    return widgetsSearchPanel(
      controllerEvent: _controller,
      loc: loc,
      context: context,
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
            auth.personalDataRevision,
          ),
        );
    final storage = accountScope.$2;
    if (storage != _loadedStorage) {
      _loadedStorage = storage;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reloadAfterStorageChange();
        }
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
      appBar: widgetsWhiteAppBar(
        title: loc.memoryTrace,
        titleWidget: Align(
          alignment: Alignment.centerLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: loadState.$1 ? null : () => _onAddPressed(context),
              style: FilledButton.styleFrom(
                minimumSize: const Size(72, 48),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              icon: const Icon(Icons.add),
              label: Text(loc.add, maxLines: 1, softWrap: false),
            ),
          ),
        ),
        enableSearchAndExport: true,
        enableUpload: widget.auth.isSysAdmin,
        handler: _appBarHandler,
        showMap: _showMap,
        onToggleMap: () => setState(() => _showMap = !_showMap),
        loc: loc,
      ),
      body: (!_hasLoaded || (loadState.$1 && !loadState.$3))
          ? const Center(child: CircularProgressIndicator())
          : loadState.$2 && !loadState.$3
          ? Center(
              child: MemoryLoadError(
                onRetry: () => _controller.loadEvents(
                  isGetPublicEvents: false,
                  force: true,
                ),
              ),
            )
          : Column(
              children: [
                MemoryRefreshFeedback(
                  loading: loadState.$1,
                  failed: loadState.$2,
                  onRetry: () => _controller.loadEvents(
                    isGetPublicEvents: false,
                    force: true,
                  ),
                ),
                const SubscriptionUsageBanner(resource: 'memory_trace'),
                AnimatedBuilder(
                  animation: _appBarHandler,
                  builder: (_, _) => Selector<ControllerEvent, int>(
                    selector: (_, controller) => controller.filterRevision,
                    builder: (_, _, _) => _buildSearchPanel(loc, context),
                  ),
                ),
                Expanded(
                  // ✅ 讓 ListView 可以使用剩餘高度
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
                          c.hasMoreMemory,
                          (
                            c.modelEvent.searchFilter.keywords,
                            c.modelEvent.searchFilter.startDate,
                            c.modelEvent.searchFilter.endDate,
                          ),
                        ),
                        builder: (_, result, _) {
                          final (
                            visibleEvents,
                            cityCounts,
                            total,
                            selected,
                            hasMore,
                            filter,
                          ) = result;
                          return Column(
                            children: [
                              MemoryCityFilters(
                                counts: cityCounts,
                                total: total,
                                selected: selected,
                                onSelected: _showCityList,
                              ),
                              Expanded(
                                child: WidgetsMemoryScrollScope(
                                  filter: (accountScope, filter, selected),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    switchInCurve: Curves.easeOut,
                                    switchOutCurve: Curves.easeOut,
                                    child: visibleEvents.isEmpty && !hasMore
                                        ? KeyedSubtree(
                                            key: const ValueKey('empty'),
                                            child: MemoryEmptyState(
                                              text: loc.memoryTraceZero,
                                              onClear:
                                                  (selected != null ||
                                                      _controller
                                                          .hasActiveSearchFilters)
                                                  ? _controller
                                                        .clearSearchFilters
                                                  : null,
                                            ),
                                          )
                                        : _showMap
                                        ? KeyedSubtree(
                                            key: const ValueKey('map'),
                                            child: WidgetsEventMap(
                                              counts: cityCounts,
                                              onCitySelected: _showCityList,
                                            ),
                                          )
                                        : KeyedSubtree(
                                            key: const ValueKey('list'),
                                            child: WidgetsMemoryList(
                                              filteredEvents: visibleEvents,
                                              auth: widget.auth,
                                              controllerEvent: _controller,
                                              scrollController:
                                                  _controller.scrollController,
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
}
