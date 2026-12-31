import 'dart:async';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';

import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_account_lookup.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/model_linked_ledger_picker_account.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/widgets_account_image_dialog.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/app_shell.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/page_auth_check.dart';
import 'package:life_pilot/calendar/page_offline_calendar.dart';
import 'package:life_pilot/calendar/calendar_day_rollover.dart';
import 'package:life_pilot/calendar/controller_notification.dart';
import 'package:life_pilot/calendar/controller_offline_calendar.dart';
import 'package:life_pilot/calendar/model_calendar_completion_status.dart';
import 'package:life_pilot/calendar/page_calendar_add.dart';
import 'package:life_pilot/event/event_copy_flow.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/game/page_game_list.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/widgets_offline_game_lease.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/controller_offline_export.dart';
import 'package:life_pilot/local_storage/controller_offline_home.dart';
import 'package:life_pilot/local_storage/controller_offline_memory.dart';
import 'package:life_pilot/local_storage/model_offline_ledger_entry.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_settings.dart';
import 'package:life_pilot/local_storage/widgets_device_data_export_button.dart';
import 'package:life_pilot/local_storage/widgets_device_data_export_dialog.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/widgets_memory_results.dart';
import 'package:life_pilot/memory_trace/widgets_memory_toolbar.dart';
import 'package:life_pilot/memory_trace/memory_browse_presentation.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_sheet.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_feedback.dart';
import 'package:life_pilot/event/model_event_search_index.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/apps/family_handbook_entry.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';
import 'package:life_pilot/accounting/controller_ledger_account_browse.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/model_ledger_entry_date.dart';
import 'package:life_pilot/record_statistics/controller_ledger_entry_opening.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/subscription/controller_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/controller_date_cleanup_refresh.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_detail_app_bar.dart';
import 'package:life_pilot/memory_trace/widgets_memory_paging.dart';
import 'package:life_pilot/memory_trace/widgets_memory_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:provider/provider.dart';

typedef _LinkedOfflineEntry = ({
  OfflineRecordKind kind,
  Map<String, dynamic> account,
  ModelLinkedEntryDraft event,
  VoidCallback onChanged,
});

class PageOfflineWorkspace extends StatefulWidget {
  const PageOfflineWorkspace({
    required this.access,
    required this.profile,
    super.key,
  }) : _linkedEntry = null;
  const PageOfflineWorkspace._linked({
    required this.access,
    required this.profile,
    required _LinkedOfflineEntry entry,
  }) : _linkedEntry = entry;
  final ControllerOfflineAccess access;
  final OfflineProfile profile;
  final _LinkedOfflineEntry? _linkedEntry;

  @override
  State<PageOfflineWorkspace> createState() => _PageOfflineWorkspaceState();
}

class _PageOfflineWorkspaceState extends State<PageOfflineWorkspace> {
  static const _pages = {
    PageType.personalEvent: OfflineRecordKind.calendar,
    PageType.memoryTrace: OfflineRecordKind.memories,
    PageType.accountRecords: OfflineRecordKind.accounting,
    PageType.pointsRecord: OfflineRecordKind.points,
  };
  static const _menu = [
    PageType.home,
    PageType.personalEvent,
    PageType.accountRecords,
    PageType.pointsRecord,
    PageType.memoryTrace,
    PageType.game,
  ];
  bool get _pointsAllowed => widget.profile.allowsModule('pointsRecord');
  bool get _gamesAllowed => widget.profile.allowsModule('game');
  bool _allowsPage(PageType page) => switch (page) {
    PageType.pointsRecord => _pointsAllowed,
    PageType.game => _gamesAllowed,
    _ => _menu.contains(page),
  };
  late final _controller = ControllerOfflineRecords(
    widget.access,
    widget.profile,
  );
  late final _memory = ControllerOfflineMemory(_controller);
  late final _statistics = ServiceOfflineRecordStatistics(
    widget.access,
    widget.profile,
  );
  final _ledgerCategories = <OfflineRecordKind, AccountCategory>{};
  AccountCategory _ledgerCategory(OfflineRecordKind kind) =>
      _ledgerCategories[kind] ?? AccountCategory.personal;
  OfflineRecordKind _kind = OfflineRecordKind.calendar;
  bool _atHome = true;
  Object _memoryViewVisit = Object();
  bool _homeScheduleExpanded = false;
  final _memoryBrowse = MemoryBrowsePresentation();
  ControllerOfflineCalendar? _calendar;
  final _homeLedgerKeys = {
    OfflineRecordKind.accounting: GlobalKey(),
    OfflineRecordKind.points: GlobalKey(),
  };
  final _homeScheduleKey = GlobalKey();
  final _ledgerSearch = TextEditingController();
  final _filters = ControllerLedgerFilters();
  final _ledgerBrowse = ControllerLedgerAccountBrowse();
  final _newEntryDate = ModelLedgerEntryDate();
  late final _ledgerPages = ControllerLedgerPagination<OfflineLedgerPageRow>(
    canRead: () => identical(widget.access.active, widget.profile),
    accessChanges: widget.access,
  );
  late final _home = ControllerOfflineHome.forRecords(_controller);
  CalendarDayRollover? _homeDayRollover;
  Map<String, dynamic>? _parent;
  ({OfflineHomeSection section, String? accountId})? _entryReturnHome;
  bool _entryChanged = false;
  ({
    OfflineRecordKind kind,
    LedgerExplorerPage<OfflineLedgerPageRow>? page,
    ({Object viewport, bool requestedMore}) navigation,
    TextEditingValue search,
    String appliedSearch,
  })?
  _returnOverview;
  final _entryOpening = ControllerLedgerEntryOpening();
  late final _deviceExport = ControllerOfflineExport(
    widget.access,
    widget.profile,
  );

  LedgerExplorerFilter _ledgerFilter() {
    final loc = AppLocalizations.of(context)!;
    return _filters.query(
      categories: _kind.isEntry ? _entryCategories : const [],
      label: (key) => RecordCategories.label(loc, key),
      currency: _kind.isEntry && _kind.needsCurrency
          ? parseOptionalStringValue(_parent?['main_currency']) ??
                currencyList.first
          : null,
    );
  }

  Future<void> _loadLedger({
    LedgerExplorerPage<OfflineLedgerPageRow>? restored,
    ({Object viewport, bool requestedMore})? restoredNavigation,
  }) {
    final kind = _kind;
    final parentId = _parent?['id'] as String?;
    final filter = _ledgerFilter();
    final category = kind.isLedger ? _ledgerCategory(kind) : null;
    final scope = (
      kind,
      parentId,
      category,
      filter.normalizedKeyword,
      filter.category,
      filter.currency,
      filter.positive,
      filter.fromDay,
      filter.throughDay,
      (filter.categoryKeys.toList()..sort()).join(','),
    );
    return _ledgerPages.start(
      (offset) => _controller.readWorkspaceLedgerPage(
        kind,
        parentId: parentId,
        offset: offset,
        accountCategory: category,
        filter: filter,
      ),
      scope: scope,
      restored: restored,
      restoredNavigation: restoredNavigation,
    );
  }

  Iterable<String> get _entryCategories => _kind.needsCurrency
      ? RecordCategories.accounting
      : RecordCategories.points;

  void _section(OfflineRecordKind kind, [Map<String, dynamic>? parent]) {
    if (!widget.profile.allowsResource(kind.resource)) return;
    _ledgerBrowse.changed();
    _memoryViewVisit = Object();
    if (kind.isEntry) {
      _controller.selectLedgerDraftAccount(
        kind.parent!,
        parseOptionalStringValue(parent?['id']),
      );
    }
    final previous = !_atHome && _kind.isLedger && kind.isEntry
        ? (
            kind: _kind,
            page: _ledgerPages.page,
            navigation: _ledgerPages.navigationState,
            search: _ledgerSearch.value,
            appliedSearch: _filters.keyword,
          )
        : null;
    _filters.cancelPending();
    _ledgerSearch.clear();
    setState(() {
      _returnOverview = previous;
      _entryChanged = false;
      _entryReturnHome = kind.isEntry && _atHome
          ? (
              section: _homeLedgerSection(kind.parent!),
              accountId: parseOptionalStringValue(parent?['id']),
            )
          : null;
      _atHome = false;
      _memoryBrowse.reset();
      _filters.reset();
      _newEntryDate.reset();
      _kind = kind;
      _parent = parent;
      if (kind.isLedger || kind.isEntry) {
        _loadLedger();
      } else {
        _ledgerPages.clear();
      }
    });
    if (kind == OfflineRecordKind.memories) _memory.open(_memorySearchLabels());
  }

  void _backFromEntry() {
    if (widget._linkedEntry != null) {
      Navigator.pop(context);
      return;
    }
    final previous = _returnOverview;
    if (_entryReturnHome case final target?) {
      final changedId = _entryChanged ? target.accountId : null;
      _showHome();
      if (changedId != null) {
        unawaited(_refreshSelectedHomeLedger(target.section, changedId));
      }
    } else if (previous != null) {
      _filters.cancelPending();
      setState(() {
        _kind = previous.kind;
        _parent = null;
        _returnOverview = null;
        _entryChanged = false;
        _ledgerSearch.value = previous.search;
        _filters.reset();
        _filters.applyKeyword(previous.appliedSearch);
        _loadLedger(
          restored: previous.page,
          restoredNavigation: previous.navigation,
        );
      });
      if (normalizeStringValue(previous.search.text) != _filters.keyword) {
        _searchLedger(previous.search.text);
      }
    } else {
      _section(_kind.parent!);
    }
  }

  void _applyLedgerSearch(String text) {
    _ledgerBrowse.changed();
    _filters.applyKeyword(text);
    unawaited(_loadLedger());
  }

  EventSearchLabels _memorySearchLabels() {
    final loc = AppLocalizations.of(context)!;
    return (
      free: loc.free,
      pay: loc.pay,
      indoor: loc.indoor,
      outdoor: loc.outdoor,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget._linkedEntry case final entry?) {
      _kind = entry.kind;
      _parent = entry.account;
      _atHome = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(widget.access.active, widget.profile)) {
          _loadLedger();
        }
      });
    } else {
      _homeDayRollover = CalendarDayRollover(() {
        if (identical(widget.access.active, widget.profile)) {
          unawaited(_home.refreshAll());
        }
      });
      unawaited(_home.refreshAll());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Defer notification of the already-mounted listener until after build.
    if (_kind == OfflineRecordKind.memories) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _kind == OfflineRecordKind.memories) {
          _memory.configure(_memorySearchLabels());
        }
      });
    }
  }

  @override
  void dispose() {
    _ledgerBrowse.dispose();
    _homeDayRollover?.dispose();
    _calendar?.dispose();
    _filters.cancelPending();
    _ledgerSearch.dispose();
    _memory.dispose();
    _deviceExport.dispose();
    _ledgerPages.dispose();
    _home.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openPage(PageType page) {
    if (!_allowsPage(page)) return;
    if (page == PageType.game) {
      unawaited(_openGames());
    } else if (page == PageType.home) {
      _showHome();
      unawaited(_home.refreshAll());
    } else if (_pages[page] case final kind?) {
      _section(kind);
    }
  }

  void _showHome() {
    _ledgerBrowse.changed();
    _memoryViewVisit = Object();
    _filters.cancelPending();
    setState(() {
      _atHome = true;
      _entryChanged = false;
      _entryReturnHome = null;
      _returnOverview = null;
      _ledgerPages.clear();
    });
  }

  Widget _buildHome() => ListenableBuilder(
    listenable: _home,
    builder: (context, _) {
      if (!identical(widget.access.active, widget.profile) ||
          !widget.profile.validAt(DateTime.now())) {
        return const SizedBox.shrink();
      }
      final overview = _home.todayOverview;
      return DashboardBody(
        scrollKey: PageStorageKey(('offline-home', widget.profile.account)),
        onRefresh: _home.refreshAll,
        sections: [
          TodayLifeOverviewCard(
            overview: overview,
            scheduleFailed: _home.failed(OfflineHomeSection.schedule),
            onRetrySchedule: () => _home.refresh(OfflineHomeSection.schedule),
            onAddSchedule: _allowsPage(PageType.personalEvent)
                ? _newHomeSchedule
                : null,
            accountingQuickAddEnabled:
                overview.accounting.ready &&
                !_home.quickEntry.switchingLedger(points: false),
            pointsQuickAddEnabled:
                overview.points.ready &&
                !_home.quickEntry.switchingLedger(points: true),
            showPoints: _pointsAllowed,
            onSchedulePressed: _showHomeSchedule,
            onAccountingPressed: () =>
                _showHomeLedger(OfflineRecordKind.accounting),
            onPointsPressed: () => _showHomeLedger(OfflineRecordKind.points),
            onAccountingQuickAdd: () => _quickAdd(OfflineRecordKind.accounting),
            onPointsQuickAdd: _pointsAllowed
                ? () => _quickAdd(OfflineRecordKind.points)
                : null,
          ),
          TodayScheduleCard(
            key: _homeScheduleKey,
            isExpanded: _homeScheduleExpanded,
            onExpansionChanged: (value) {
              setState(() => _homeScheduleExpanded = value);
            },
            events: overview.events,
            hasSnapshot: overview.scheduleReady,
            isLoading: _home.loading(OfflineHomeSection.schedule),
            hasLoadFailed: _home.failed(OfflineHomeSection.schedule),
            onRetry: () async {
              if (_hasCurrentHomeView()) {
                await _home.refresh(OfflineHomeSection.schedule);
              }
            },
            accountingAvailable:
                _home.ledgerTarget(OfflineHomeSection.accounting) != null,
            pointsAvailable:
                _pointsAllowed &&
                _home.ledgerTarget(OfflineHomeSection.points) != null,
            memoryAvailable: widget.profile.allowsResource(
              OfflineRecordKind.memories.resource,
            ),
            onComplete: (event) => _completeHomeEvent(event),
            onOpenCalendar: () => _openPage(PageType.personalEvent),
            referenceActions: (event) => WidgetsOfflineEventReference.schedule(
              city: event.city,
              location: event.location,
              url: event.masterUrl,
              isCurrent: _hasCurrentHomeView,
            ),
          ),
          _homeLedger(OfflineRecordKind.accounting),
          if (_pointsAllowed) _homeLedger(OfflineRecordKind.points),
        ],
      );
    },
  );

  void _showHomeLedger(OfflineRecordKind kind) {
    _setHomeLedgerExpanded(kind, true);
    revealDashboardSection(
      _homeLedgerKeys[kind]!,
      isCurrent: _hasCurrentHomeView,
    );
  }

  void _setHomeLedgerExpanded(OfflineRecordKind kind, bool expanded) {
    _home.setLedgerExpanded(_homeLedgerSection(kind), expanded);
  }

  bool _hasCurrentHomeView() =>
      mounted &&
      _atHome &&
      identical(widget.access.active, widget.profile) &&
      widget.profile.validAt(DateTime.now());

  static OfflineHomeSection _homeLedgerSection(OfflineRecordKind kind) =>
      kind == OfflineRecordKind.points
      ? OfflineHomeSection.points
      : OfflineHomeSection.accounting;

  Future<void> _refreshSelectedHomeLedger(
    OfflineHomeSection section,
    String id,
  ) async {
    try {
      await _home.refreshLedgerIfSelected(section, id);
    } catch (_) {
      // The home card exposes a read-only retry for the failed summary.
    }
  }

  Widget _homeLedger(OfflineRecordKind kind) {
    final points = kind == OfflineRecordKind.points;
    final section = _homeLedgerSection(kind);
    final state = _home.ledgerCard(section);
    final id = state.accountId;
    final target = _home.ledgerTarget(section);
    final switching = _home.quickEntry.switchingLedger(points: points);
    final canOpen = _home.quickEntry.captureLedgerAction(
      points: points,
      readTarget: () => _home.ledgerSelection(section).$1,
      isSessionCurrent: _hasCurrentHomeView,
    );
    final loc = AppLocalizations.of(context)!;
    final expanded = _home.isLedgerExpanded(section);
    final selector = DashboardAccountSelector(
      captureScope: () => _ledgerRouteScope(() => _atHome),
      icon: points ? Icons.stars : Icons.account_balance_wallet,
      points: points,
      selectedAccountId: id,
      selectedAccountName: _homeAccountName(target?.name),
      accountPageLabel: points ? loc.pointsRecord : loc.accountRecords,
      onOpenAccountPage: () => _section(kind),
      loadAccounts: _deviceAccountLoader(kind),
      onChanged: (option) => _home.changeLedgerSelection(
        _homeLedgerSection(kind),
        () => _controller.selectHomeLedger(kind, option?.id),
      ),
    );
    return DashboardLedgerCard(
      key: _homeLedgerKeys[kind],
      points: points,
      state: state,
      isExpanded: expanded,
      onExpansionChanged: (value) => _setHomeLedgerExpanded(kind, value),
      selector: selector,
      onOpen: switching
          ? null
          : () {
              if (!canOpen()) return;
              if (id == null) {
                _section(kind);
              } else {
                unawaited(_openHomeLedgerDetails(kind, id, canOpen));
              }
            },
      onQuickAdd: switching ? null : () => unawaited(_quickAdd(kind)),
      onRetrySummary: () async {
        if (_hasCurrentHomeView() && _home.ledgerTarget(section)?.id == id) {
          await _home.refresh(section);
        }
      },
      onRetryPreview: () async {
        if (_hasCurrentHomeView() && _home.ledgerTarget(section)?.id == id) {
          await _home.retryLedgerPreview(section);
        }
      },
      totals: id == null || state.summaryRevision == null
          ? null
          : WidgetsRecordTotals(
              accountId: id,
              kind: points
                  ? RecordStatisticsKind.points
                  : RecordStatisticsKind.accounting,
              currency: points ? null : state.currency,
              revision: state.summaryRevision,
              showStatistics: false,
              offline: _statistics,
            ),
    );
  }

  Future<void> _openHomeLedgerDetails(
    OfflineRecordKind kind,
    String id,
    bool Function() isCurrent,
  ) => _home.quickEntry.runForLedger(
    points: kind == OfflineRecordKind.points,
    open: () async {
      final scope = (
        changes: Listenable.merge([widget.access, _home]),
        isCurrent: isCurrent,
      );
      final account = await resolveHomeQuickAccount(
        context,
        scope: scope,
        read: () => _controller.readHomeLedgerAccount(kind, id),
      );
      if (account != null && isCurrent()) _section(kind.child!, account);
    },
  );

  String? _homeAccountName(String? name) {
    return name == widget.profile.account
        ? AppLocalizations.of(context)!.accountDefault
        : name;
  }

  void _showHomeSchedule() {
    setState(() => _homeScheduleExpanded = true);
    revealDashboardSection(_homeScheduleKey, isCurrent: _hasCurrentHomeView);
  }

  Future<void> _newHomeSchedule() async {
    if (!_hasCurrentHomeView() || !_allowsPage(PageType.personalEvent)) return;
    final calendar = _calendarController;
    await runWithSourceRouteScope(
      context,
      _ledgerRouteScope(() => _atHome && calendar.canAdd),
      (scope) => openEventEditor(
        context,
        scope: scope,
        builder: (_) => PageCalendarAdd.offline(
          offlineAccount: calendar.account,
          loadOfflineEventsOfDay: calendar.readEventsForConflict,
          saveOffline: calendar.saveWithFeedback,
          initialDate: DateTime.now(),
        ),
        onSaved: (_) => _home.refresh(OfflineHomeSection.schedule),
      ),
    );
  }

  Future<void> _completeHomeEvent(CalendarEvent event) async {
    final scope = _ledgerRouteScope(() => _atHome);
    final notifications = context.read<ControllerNotification?>();
    final accounting = _home.ledgerTarget(OfflineHomeSection.accounting);
    final accountingId = accounting?.id;
    final allowPoints = _pointsAllowed;
    final points = allowPoints
        ? _home.ledgerTarget(OfflineHomeSection.points)
        : null;
    final pointsId = points?.id;
    final targetsCurrent = ControllerHomeQuickEntry.captureSelection(
      readSelection: () => (
        _home.ledgerSelection(OfflineHomeSection.accounting),
        allowPoints ? _home.ledgerSelection(OfflineHomeSection.points) : null,
      ),
      isSessionCurrent: () =>
          scope.isCurrent() &&
          !_home.quickEntry.switchingLedger(points: false) &&
          (!allowPoints ||
              (_pointsAllowed &&
                  !_home.quickEntry.switchingLedger(points: true))) &&
          _home.ledgerSelection(OfflineHomeSection.accounting).$1 ==
              accountingId &&
          (!allowPoints ||
              _home.ledgerSelection(OfflineHomeSection.points).$1 == pointsId),
    );
    bool checkTargets() {
      if (!scope.isCurrent()) return false;
      if (targetsCurrent()) return true;
      showEventCompletionAccountsChanged(context);
      return false;
    }

    if (!checkTargets()) return;
    ({(bool, String)? accounting, (bool, String)? points})? defaults;
    try {
      defaults = await _controller.completionLedgerDefaults(
        accountingId: accountingId,
        pointsId: pointsId,
      );
    } catch (_) {
      // If defaults cannot be loaded, the form can still use neutral defaults.
    }
    if (!checkTargets()) return;
    final choice = await showEventCompletionSheet(
      context,
      eventName: event.name,
      accountingAccountName: _homeAccountName(accounting?.name),
      accountingCurrency: accounting?.currency ?? '',
      pointAccountName: _homeAccountName(points?.name),
      allowPoints: allowPoints,
      scope: (
        changes: Listenable.merge([scope.changes, _home]),
        isCurrent: targetsCurrent,
      ),
      allowMemory: widget.profile.allowsResource(
        OfflineRecordKind.memories.resource,
      ),
      initialAccountingIsIncome: defaults?.accounting?.$1 ?? false,
      initialAccountingCategory:
          defaults?.accounting?.$2 ?? RecordCategories.uncategorized,
      initialPointsArePositive: defaults?.points?.$1 ?? true,
      initialPointCategory:
          defaults?.points?.$2 ?? RecordCategories.uncategorized,
    );
    if (!checkTargets() || choice == null) return;
    final ModelEventCompletionResult result;
    try {
      result = await _controller.completeWithRecords(
        id: event.id,
        recordedAt: choice.recordedAt,
        addToMemory: choice.addToMemory,
        accountingId: accountingId,
        pointsId: pointsId,
        income: choice.incomeValue,
        incomeCategory: choice.incomeCategory,
        expense: choice.expenseValue,
        expenseCategory: choice.expenseCategory,
        points: choice.pointValue,
        pointCategory: choice.pointCategory,
        canWriteLinkedRecords: targetsCurrent,
      );
    } catch (_) {
      if (scope.isCurrent()) {
        if (checkTargets()) {
          showEventCompletionFeedback(
            context,
            const ModelEventCompletionResult.notCompleted(rolledBack: true),
          );
        }
      }
      return;
    }
    if (result.scheduleSaved ||
        result.skippedStatus == CalendarCompletionStatus.alreadyCompleted) {
      _calendar?.publishCompletedEvent(
        event.id,
        start: event.startDate,
        end: event.endDate,
      );
    }
    final feedback = await _home.finishCompletion(
      result,
      eventId: event.id,
      notifications: notifications,
      isViewCurrent: scope.isCurrent,
    );
    if (scope.isCurrent()) {
      showEventCompletionFeedback(context, feedback, scope: scope);
    }
  }

  Future<void> _quickAdd(OfflineRecordKind kind) =>
      _home.quickEntry.runForLedger(
        points: kind == OfflineRecordKind.points,
        open: () => _openQuickAdd(kind),
      );

  RouteViewScope _ledgerRouteScope([bool Function()? isInView]) {
    final access = widget.access;
    final profile = widget.profile;
    final parent = WidgetsRouteScope.maybeOf(context);
    return (
      changes: parent == null
          ? access
          : Listenable.merge([access, parent.changes]),
      isCurrent: () =>
          mounted &&
          parent?.isCurrent() != false &&
          identical(access.active, profile) &&
          profile.validAt(DateTime.now()) &&
          (isInView?.call() ?? true),
    );
  }

  Future<void> _openQuickAdd(OfflineRecordKind kind) async {
    if (_entryOpening.isOpening) return;
    final section = _homeLedgerSection(kind);
    final session = _ledgerRouteScope(() => _atHome);
    final isCurrent = ControllerHomeQuickEntry.captureSelection(
      readSelection: () => _home.ledgerSelection(section),
      isSessionCurrent: session.isCurrent,
    );
    final scope = (
      changes: Listenable.merge([session.changes, _home]),
      isCurrent: isCurrent,
    );
    if (!isCurrent()) return;
    try {
      var id = _home.ledgerTarget(section)?.id;
      if (id != null) {
        final selection = await resolveHomeQuickAccount(
          context,
          scope: scope,
          // An absent selection is a successful read, not a failed lookup.
          read: () async => (id: await _controller.explicitHomeLedgerId(kind)),
        );
        if (selection == null || !isCurrent()) return;
        if (selection.id != id) id = null;
      }
      final temporary = id == null;
      if (id == null) {
        final choice = await pickDashboardAccountForEntry(
          context,
          loadAccounts: _deviceAccountLoader(kind),
          scope: scope,
          points: kind == OfflineRecordKind.points,
        );
        if (choice == null || !isCurrent()) return;
        id = choice.id;
      }
      if (!mounted || !isCurrent() || id.isEmpty) return;
      final targetId = id;
      final current = await resolveHomeQuickAccount(
        context,
        scope: scope,
        read: () => _controller.readHomeLedgerAccount(kind, targetId),
      );
      if (current == null || !isCurrent()) return;
      await _editLedgerEntry(
        kind.child!,
        current,
        targetId,
        null,
        homeScope: scope,
        temporaryHomeAccount: temporary,
      );
    } catch (_) {
      if (isCurrent()) {
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.accountListLoadFailed)));
      }
    }
  }

  void _searchLedger(String text) {
    _ledgerBrowse.changed();
    _filters.debounce(text, () => unawaited(_loadLedger()));
  }

  Widget _recordExplorer() {
    final points = !_kind.needsCurrency;
    final kind = _kind;
    final parentId = _parent?['id'];
    void apply() => unawaited(_loadLedger());
    return WidgetsLedgerRecordFilters(
      searchController: _ledgerSearch,
      points: points,
      category: _filters.category,
      direction: _filters.positive,
      fromDay: _filters.fromDay,
      throughDay: _filters.throughDay,
      onDatesSelected: (start, end) => _filters.selectDates(start, end, apply),
      onClearAll: () => _filters.clearAll(apply),
      captureScope: () {
        final scope = _ledgerRouteScope(
          () => !_atHome && _kind == kind && _parent?['id'] == parentId,
        );
        return (
          changes: Listenable.merge([
            scope.changes,
            _ledgerBrowse,
            _ledgerPages,
          ]),
          isCurrent: scope.isCurrent,
        );
      },
      onDirectionSelected: (value) =>
          _filters.selectDirection(value, () => unawaited(_loadLedger())),
      onSearchChanged: _searchLedger,
      onCategorySelected: (value) =>
          _filters.selectCategory(value, () => unawaited(_loadLedger())),
    );
  }

  Future<void> _exportMemories() async {
    final loc = AppLocalizations.of(context)!;
    final exporter = context.read<ServiceExportPlatform>();
    final visit = _memoryViewVisit;
    final scope = _ledgerRouteScope(
      () =>
          identical(_memoryViewVisit, visit) &&
          !_atHome &&
          _kind == OfflineRecordKind.memories,
    );
    await runMemoryExport(
      context,
      storage: DataStorageLocation.local,
      scope: (
        changes: Listenable.merge([scope.changes, _ledgerBrowse, _ledgerPages]),
        isCurrent: scope.isCurrent,
      ),
      export: () => _deviceExport.export(
        exporter: exporter,
        loc: loc,
        memoriesOnly: true,
      ),
    );
  }

  Future<void> _exportDeviceSettings(BuildContext source) {
    final loc = AppLocalizations.of(source)!;
    final exporter = context.read<ServiceExportPlatform>();
    final scope = _ledgerRouteScope();
    return showDeviceDataExport(
      source,
      scope: scope,
      selection: _deviceExport.deviceExcelScope,
      controller: _deviceExport,
      export: () => _deviceExport.export(exporter: exporter, loc: loc),
    );
  }

  Future<void> _openOfflineStorageSettings() async {
    final controller = ControllerPersonalDateCleanup.offline(
      widget.access,
      widget.profile,
      RepositoryPersonalDateCleanup(store: widget.access.profiles.store),
    );
    if (!controller.isCurrent) return;
    final changes = widget.access;
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) {
          final loc = AppLocalizations.of(context)!;
          return WidgetsRouteScope(
            changes: changes,
            isCurrent: () => controller.isCurrent,
            child: Scaffold(
              appBar: AppBar(title: Text(loc.dataStorageTitle)),
              body: WidgetsDataStorageSettings(
                location: DataStorageLocation.local,
                pinOffline: true,
                deviceExport: WidgetsDeviceDataExportButton(
                  exportState: _deviceExport,
                  onExport: () => _exportDeviceSettings(context),
                ),
                cleanup: SubscriptionDataCleanup(
                  embedded: true,
                  dateOnly: true,
                  offlineController: controller,
                  onOfflineCommitted: (changed) {
                    if (mounted &&
                        changed.contains(PersonalCleanupModule.memories)) {
                      _memory.invalidateAfterCleanup();
                    }
                  },
                  prepareOfflineRefresh: _prepareOfflineCleanupRefresh,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Object? _offlineCleanupRefreshToken;

  DateCleanupRefresh _prepareOfflineCleanupRefresh() {
    final token = _offlineCleanupRefreshToken = Object();
    bool current() =>
        mounted &&
        identical(_offlineCleanupRefreshToken, token) &&
        identical(widget.access.active, widget.profile) &&
        widget.profile.validAt(DateTime.now());

    Future<bool> home(OfflineHomeSection section) async {
      await _home.refresh(section);
      return !_home.failed(section);
    }

    List<DateCleanupRead> ledger(
      OfflineRecordKind kind,
      OfflineHomeSection section,
    ) => [
      () async {
        _controller.invalidateLedgerModuleStatistics(kind);
        return true;
      },
      () async {
        bool visible() => !_atHome && (_kind == kind || _kind.parent == kind);
        if (!visible()) return true;
        await _loadLedger();
        return !visible() || _ledgerPages.error == null;
      },
      () => home(section),
    ];

    return DateCleanupRefreshPlan(
      isCurrent: current,
      reads: {
        PersonalCleanupModule.calendar: [
          () async {
            final calendar = _calendar;
            if (calendar == null) return true;
            return calendar.refreshAfterCleanup(
              visible: !_atHome && _kind == OfflineRecordKind.calendar,
            );
          },
          () => home(OfflineHomeSection.schedule),
        ],
        PersonalCleanupModule.accounting: ledger(
          OfflineRecordKind.accounting,
          OfflineHomeSection.accounting,
        ),
        PersonalCleanupModule.points: ledger(
          OfflineRecordKind.points,
          OfflineHomeSection.points,
        ),
        PersonalCleanupModule.memories: [
          () async {
            bool visible() => !_atHome && _kind == OfflineRecordKind.memories;
            if (!visible()) return true;
            await _memory.refresh();
            return !visible() || _memory.error == null;
          },
        ],
      },
    ).run;
  }

  bool _openingGames = false;

  Future<void> _openGames() async {
    if (!_gamesAllowed || _openingGames) return;
    _openingGames = true;
    final service = ServiceOfflineGame(widget.access, widget.profile);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => WidgetsOfflineGameLease(
            service: service,
            child: PageGameList.offline(offline: service),
          ),
        ),
      );
    } finally {
      service.clearQuestionBanks();
      _openingGames = false;
    }
  }

  Future<void> _openLedgerEntryEditor([Map<String, dynamic>? row]) async {
    final kind = _kind;
    final parent = _parent;
    final id = row?['id'] as String?;
    final parentId = parent?['id'] as String?;
    if (kind.isEntry && parent != null && parentId != null) {
      await _editLedgerEntry(kind, parent, parentId, id, visibleRow: row);
    }
  }

  Future<void> _editLedgerAccount(
    OfflineRecordKind kind,
    Map<String, dynamic> row,
  ) async {
    final id = row['id'] as String?;
    if (id == null) return;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    await showLedgerAccountIdentityEditor(
      context,
      name: parseStringValue(row['account']),
      category: parseStringValue(row['category']),
      currency: kind.needsCurrency
          ? parseOptionalStringValue(row['main_currency']) ??
                _controller.newLedgerCurrency(kind)
          : null,
      points: kind == OfflineRecordKind.points,
      scope: scope,
      onSave: (draft) => _controller.saveLedgerOverviewAccount(
        kind,
        id: id,
        name: draft.name,
        category: draft.category,
        visibleCategory: () => _ledgerCategory(kind),
        keyword: () => _filters.keyword,
        isCurrent: scope.isCurrent,
        pages: _ledgerPages,
      ),
    );
  }

  Future<void> _addLedgerAccount() async {
    final kind = _kind;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    await showLedgerAccountCreator(
      context,
      scope: scope,
      category: _ledgerCategory(kind),
      points: kind == OfflineRecordKind.points,
      currency: _controller.newLedgerCurrency(kind),
      onSave: (draft) => _controller.saveLedgerOverviewAccount(
        kind,
        name: draft.name,
        category: draft.category,
        currency: draft.currency,
        visibleCategory: () => _ledgerCategory(kind),
        keyword: () => _filters.keyword,
        isCurrent: scope.isCurrent,
        pages: _ledgerPages,
      ),
    );
  }

  void _chooseLedgerCategory(AccountCategory category) {
    if (!_kind.isLedger || _ledgerCategory(_kind) == category) return;
    _ledgerBrowse.changed();
    setState(() {
      _ledgerCategories[_kind] = category;
      _loadLedger();
    });
  }

  RouteViewScope _captureMemoryRouteScope() {
    final canRead = _memory.captureDataScope();
    final visit = _memoryViewVisit;
    final session = _ledgerRouteScope(
      () =>
          !_atHome &&
          _kind == OfflineRecordKind.memories &&
          identical(visit, _memoryViewVisit) &&
          widget.profile.allowsResource(OfflineRecordKind.memories.resource),
    );
    return (
      changes: Listenable.merge([session.changes, _memory]),
      isCurrent: () => session.isCurrent() && canRead(),
    );
  }

  Future<void> _editMemory(
    String? id, {
    EventItem? existing,
    BuildContext? detailDialog,
    RouteViewScope? detailScope,
  }) async {
    final source = detailScope ?? _captureMemoryRouteScope();
    final feedbackScope = _captureMemoryRouteScope();
    final profile = widget.profile;
    bool current() => (detailDialog?.mounted ?? true) && source.isCurrent();
    final scope = (changes: source.changes, isCurrent: current);
    await _memory.editorOpening.run(
      isCurrent: current,
      open: () async {
        try {
          final detail =
              existing ??
              (id == null
                  ? null
                  : await readWithProtectedRetry(
                      detailDialog ?? context,
                      scope: scope,
                      read: () => _controller.readEventDetail(
                        OfflineRecordKind.memories,
                        id,
                      ),
                    ));
          if (!current() || (id != null && detail == null)) return;
          await openEventEditor(
            detailDialog ?? context,
            builder: (_) => PageMemoryAdd.offline(
              offlineOwner: profile.account,
              saveOffline: _controller.saveMemory,
              existingEvent: detail,
              isCurrent: current,
              showSavedFeedback: false,
            ),
            scope: scope,
            closeSource: detailDialog == null
                ? null
                : () => Navigator.of(detailDialog).pop(),
            onSaved: (saved) => showEditorSaveFeedback(
              context,
              _memory.memoryEditorFeedback(saved),
              isCurrent: feedbackScope.isCurrent,
            ),
          );
        } catch (_) {
          if (!current()) return;
          final loc = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
        }
      },
    );
  }

  Future<void> _editLedgerEntry(
    OfflineRecordKind kind,
    Map<String, dynamic> parent,
    String accountId,
    String? id, {
    RouteViewScope? homeScope,
    bool temporaryHomeAccount = false,
    Map<String, dynamic>? visibleRow,
  }) async {
    final fromHome = homeScope != null;
    final scope =
        homeScope ??
        _ledgerRouteScope(() => _kind == kind && identical(_parent, parent));
    if (!scope.isCurrent()) return;
    final now = _entryOpening.begin(
      id == null && !fromHome ? _newEntryDate.value : DateTime.now(),
    );
    if (now == null) return;
    setState(() {});
    try {
      Map<String, dynamic>? detail;
      try {
        detail = id == null
            ? await _controller.ledgerEntryDraft(kind, accountId: accountId)
            : await readWithProtectedRetry(
                context,
                scope: scope,
                read: () => _controller.ledgerEntryDraft(
                  kind,
                  accountId: accountId,
                  id: id,
                  visibleRow: visibleRow,
                ),
              );
      } on ManualEntryDefaultsUnavailable {
        if (!scope.isCurrent()) return;
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
      }
      if (!scope.isCurrent() || (id != null && detail == null)) return;
      final source = id == null && !fromHome
          ? widget._linkedEntry?.event
          : null;
      final draft = source == null
          ? detail
          : {...?detail, 'description': source.name};
      EditorSaveResult? feedback;
      Future<void> save(Map<String, Object?> fields) async {
        if (!scope.isCurrent()) throw StateError('Account scope changed');
        if (!fromHome) {
          feedback = await _controller.saveWorkspaceLedgerEntry(
            kind,
            id: id,
            accountId: accountId,
            fields: {...fields, if (source != null) 'event_id': source.id},
            isCurrent: scope.isCurrent,
            filter: _ledgerFilter,
            pages: _ledgerPages,
          );
          return;
        }
        await _controller.save(
          kind,
          {...fields, if (source != null) 'event_id': source.id},
          id: id,
          parentId: accountId,
        );
      }

      final currency = parseOptionalStringValue(parent['main_currency']);
      final quickEntry = fromHome && id == null
          ? (
              account: parseStringValue(parent['account']),
              temporary: temporaryHomeAccount,
            )
          : null;
      final saved = switch (kind) {
        OfflineRecordKind.accountingEntry => await showAccountingRecordDialog(
          context,
          fromHome && id == null
              ? ModelRecordEntryDefaults.homeAccountingDraft(
                  ModelRecordEntryDefaults.accountingDirectionAndCategory(
                    draft,
                  ),
                  date: now,
                  currency: currency,
                )
              : id == null
              ? ModelOfflineLedgerEntry.newAccounting(
                  draft,
                  date: now,
                  defaultCurrency: currency,
                )
              : ModelOfflineLedgerEntry.accounting(
                  draft,
                  now: now,
                  defaultCurrency: currency,
                ),
          defaultCurrency: currency,
          isNew: id == null,
          quickEntry: quickEntry,
          scope: scope,
          onSave: (value) =>
              save(ModelOfflineLedgerEntry.accountingFields(value)),
        ),
        OfflineRecordKind.pointsEntry => await showPointRecordDialog(
          context,
          fromHome && id == null
              ? ModelRecordEntryDefaults.homePointsDraft(
                  ModelRecordEntryDefaults.pointDirectionAndCategory(draft),
                  date: now,
                )
              : id == null
              ? ModelOfflineLedgerEntry.newPoints(draft, date: now)
              : ModelOfflineLedgerEntry.points(draft, now: now),
          isNew: id == null,
          quickEntry: quickEntry,
          scope: scope,
          onSave: (value) => save(ModelOfflineLedgerEntry.pointsFields(value)),
        ),
        _ => null,
      };
      if (saved != null && scope.isCurrent() && fromHome) {
        final section = _homeLedgerSection(kind.parent!);
        unawaited(
          showEditorSaveFeedback(
            context,
            EditorSaveResult(
              issues: () async {
                final issue = await editorSaveReadIssue(
                  isCurrent: scope.isCurrent,
                  read: () async {
                    await _home.refresh(section);
                    return !_home.failed(section);
                  },
                );
                return [?issue];
              }(),
            ),
            isCurrent: scope.isCurrent,
          ),
        );
      } else if (saved != null && scope.isCurrent()) {
        _entryChanged = true;
        widget._linkedEntry?.onChanged();
        _newEntryDate.didSave(created: id == null);
        if (feedback case final result?) {
          unawaited(
            showEditorSaveFeedback(context, result, isCurrent: scope.isCurrent),
          );
        }
      }
    } catch (_) {
      if (!scope.isCurrent()) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
    } finally {
      _entryOpening.finish();
      if (mounted) setState(() {});
    }
  }

  Future<void> _deleteAccount(
    String id,
    String name, {
    required AccountCategory category,
    String? currency,
  }) async {
    final kind = _kind;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    final deleted = await runLedgerAccountDeletion(
      context,
      name: name,
      category: category,
      deviceOnly: true,
      currency: currency,
      scope: scope,
      remove: () => _controller.delete(kind, id),
    );
    if (deleted && scope.isCurrent()) {
      unawaited(_controller.refreshAfterLedgerDeletion(id, _ledgerPages));
    }
  }

  Future<void> _deleteLedgerEntry(LedgerRecordTileData record) async {
    final id = record.id;
    final kind = _kind;
    final parent = _parent;
    final scope = _ledgerRouteScope(
      () => !_atHome && _kind == kind && identical(_parent, parent),
    );
    bool current() => scope.isCurrent();
    final deleted = await runLedgerRecordDeletion(
      context,
      scope: scope,
      record: record,
      accountName: parseStringValue(parent?['account']),
      remove: () async {
        await _controller.delete(kind, id);
        return true;
      },
    );
    if (deleted && current()) {
      _entryChanged = true;
      widget._linkedEntry?.onChanged();
      unawaited(_controller.refreshAfterLedgerDeletion(id, _ledgerPages));
    }
  }

  Future<bool> _deleteMemory(
    BuildContext source,
    EventItem event,
    RouteViewScope scope,
  ) async {
    final deleted = await runEventDeletionWithResult(
      source,
      name: event.name,
      date: event.startDate,
      endDate: event.endDate,
      scope: scope,
      remove: () => _memory.deleteMemory(event.id),
    );
    return deleted && scope.isCurrent();
  }

  Widget _memoryCard(AppLocalizations loc, EventItem event) {
    final scope = _captureMemoryRouteScope();
    final preview = EventViewModel.buildEventViewModel(
      event: event,
      parentLocation: '',
      canDelete: true,
      showSubEvents: false,
      loc: loc,
      tableName: TableNames.memoryTrace,
    );
    return WidgetsMemoryCard.summary(
      isCurrent: scope.isCurrent,
      eventViewModel: preview,
      offline: true,
      onOpenMap: null,
      onOpenLink: null,
      onTap: () => _openMemory(preview),
      onCopy: () {
        unawaited(
          _copyLocalEvent(
            OfflineRecordKind.memories,
            event,
            sourceScope: scope,
          ),
        );
      },
      onAccounting: () {
        unawaited(
          _openLinkedLedger(
            OfflineRecordKind.memories,
            event.id,
            OfflineRecordKind.accounting,
            eventName: event.name,
            eventDate: event.startDate,
            sourceScope: scope,
          ),
        );
      },
      onPoints: _pointsAllowed
          ? () {
              unawaited(
                _openLinkedLedger(
                  OfflineRecordKind.memories,
                  event.id,
                  OfflineRecordKind.points,
                  eventName: event.name,
                  eventDate: event.startDate,
                  sourceScope: scope,
                ),
              );
            }
          : null,
      onEdit: () => _editMemory(event.id),
      onDelete: () => _deleteMemory(context, event, scope),
    );
  }

  Future<EventCopyResult?> _copyLocalEvent(
    OfflineRecordKind sourceKind,
    EventItem preview, {
    bool hasFullSource = false,
    required RouteViewScope sourceScope,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final isCurrent = sourceScope.isCurrent;
    final visit = _memoryViewVisit;
    final memoryCurrent = _memory.captureDataScope();
    try {
      final result = await runEventCopyFlow(
        context: context,
        account: widget.profile.account,
        preview: preview,
        destinations: _controller.copyDestinations,
        scope: sourceScope,
        loadSource: () async => hasFullSource
            ? preview
            : await _controller.readEventDetail(sourceKind, preview.id),
        editorFor: (destination, template) {
          if (destination == EventCopyDestination.memory) {
            return (
              builder: (_) => PageMemoryAdd.offline(
                offlineOwner: widget.profile.account,
                saveOffline: _controller.saveMemory,
                templateEvent: template,
              ),
              dispose: null,
            );
          }
          final calendar = _calendarController;
          return (
            builder: (_) => PageCalendarAdd.offline(
              offlineAccount: widget.profile.account,
              loadOfflineEventsOfDay: calendar.readEventsForConflict,
              saveOffline: calendar.saveWithFeedback,
              templateEvent: template,
            ),
            dispose: null,
          );
        },
      );
      if (result?.destination == EventCopyDestination.memory &&
          sourceKind == OfflineRecordKind.memories &&
          isCurrent()) {
        await showEventCopyRefreshResult(
          context,
          _memory.refreshAfterCopy(
            () =>
                mounted &&
                identical(visit, _memoryViewVisit) &&
                memoryCurrent(),
          ),
        );
      }
      return result;
    } catch (_) {
      if (isCurrent()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
      }
      return null;
    }
  }

  ControllerOfflineCalendar get _calendarController =>
      _calendar ??= ControllerOfflineCalendar(
        _controller,
        notifications: context.read<ControllerNotification?>(),
      );

  DashboardAccountLoader _deviceAccountLoader(OfflineRecordKind kind) =>
      ({required search, cursor, selectedId}) async {
        final page = await _controller.readHomeAccountOptions(
          kind,
          search: search,
          cursor: cursor,
          selectedId: selectedId,
        );
        return DashboardAccountOptionPage(
          rows: [
            for (final row in page.rows)
              DashboardAccountOption(
                id: row.id,
                name: _homeAccountName(row.name) ?? '',
                category: row.category,
              ),
          ],
          nextCursor: page.nextCursor,
        );
      };

  Future<void> _openLinkedLedger(
    OfflineRecordKind sourceKind,
    String eventId,
    OfflineRecordKind ledger, {
    required String eventName,
    required DateTime? eventDate,
    required RouteViewScope sourceScope,
    BuildContext? sourceDialog,
  }) async {
    final access = widget.access;
    final profile = widget.profile;
    final entryKind = ledger.child!;
    bool current() =>
        mounted &&
        (sourceDialog?.mounted ?? true) &&
        sourceScope.isCurrent() &&
        _kind == sourceKind &&
        identical(access.active, profile) &&
        profile.validAt(DateTime.now()) &&
        (ledger != OfflineRecordKind.points || _pointsAllowed) &&
        profile.allowsResource(ledger.resource) &&
        profile.allowsResource(entryKind.resource);
    if (!current()) return;
    final source = sourceDialog ?? context;
    final loc = AppLocalizations.of(source)!;
    await runWithSourceRouteScope(
      source,
      (
        changes: Listenable.merge([access, sourceScope.changes]),
        isCurrent: current,
      ),
      (routeScope) async {
        try {
          final changedAccount =
              await openLinkedLedgerDetail<OfflineLinkedLedgerAccount>(
                context: source,
                scope: routeScope,
                findAccount: () => _controller.linkedLedger(ledger, eventId),
                pickAccount: () =>
                    showLinkedLedgerPicker<OfflineLinkedLedgerAccount>(
                      source,
                      points: ledger == OfflineRecordKind.points,
                      currency: _controller.newLedgerCurrency(ledger),
                      load: (category, search, offset, limit) =>
                          _controller.readLinkableLedgerAccounts(
                            ledger,
                            category: category,
                            search: search,
                            offset: offset,
                            limit: limit,
                          ),
                      create: (draft) => _controller.createLinkedLedger(
                        ledger,
                        draft.category,
                        draft.name,
                        eventId: eventId,
                        currency: draft.currency,
                      ),
                      idOf: (row) => row.id,
                      detailsOf: (row) => LinkedLedgerPickerAccount(
                        name: _homeAccountName(row.name) ?? '',
                        category: row.category,
                        currency: row.currency,
                      ),
                      scope: routeScope,
                    ),
                confirmAccess: () => access.confirmActive(profile),
                buildDetail: (_, account, markChanged) =>
                    PageOfflineWorkspace._linked(
                      access: access,
                      profile: profile,
                      entry: (
                        kind: entryKind,
                        account: account.toWorkspaceParent(),
                        event: ModelLinkedEntryDraft(
                          id: eventId,
                          name: eventName,
                          date: eventDate,
                          kind: sourceKind == OfflineRecordKind.memories
                              ? LinkedLedgerSourceKind.memory
                              : LinkedLedgerSourceKind.schedule,
                        ),
                        onChanged: markChanged,
                      ),
                    ),
              );
          final changedId = changedAccount?.id;
          if (changedId != null && routeScope.isCurrent()) {
            _controller.invalidateLedgerStatistics(ledger, changedId);
            await _refreshSelectedHomeLedger(
              _homeLedgerSection(ledger),
              changedId,
            );
          }
        } catch (_) {
          if (routeScope.isCurrent()) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
          }
        }
      },
    );
  }

  Future<void> _openMemory(EventViewModel preview) {
    final id = preview.id;
    final scope = _captureMemoryRouteScope();
    return showMemoryDetails(
      context: context,
      opening: _memory.detailOpening,
      scope: scope,
      preview: preview,
      read: () => _controller.readEventDetail(OfflineRecordKind.memories, id),
      builder: (dialog, event) {
        final loc = AppLocalizations.of(dialog)!;
        final editable = scope.isCurrent();
        void openLedger(OfflineRecordKind kind) {
          unawaited(
            _openLinkedLedger(
              OfflineRecordKind.memories,
              id,
              kind,
              eventName: event.name,
              eventDate: event.startDate,
              sourceScope: scope,
              sourceDialog: dialog,
            ),
          );
        }

        return WidgetsMemoryDialog(
          offline: true,
          eventViewModel: EventViewModel.buildEventViewModel(
            event: event,
            parentLocation: '',
            canDelete: editable,
            showSubEvents: true,
            loc: loc,
            tableName: TableNames.memoryTrace,
          ),
          onAccounting: () => openLedger(OfflineRecordKind.accounting),
          onPoints: _pointsAllowed
              ? () => openLedger(OfflineRecordKind.points)
              : null,
          onCopy: () => copyFromEventDetails(
            dialog,
            () => _copyLocalEvent(
              OfflineRecordKind.memories,
              event,
              hasFullSource: true,
              sourceScope: scope,
            ),
          ),
          onEdit: editable
              ? () => unawaited(
                  _editMemory(
                    id,
                    existing: event,
                    detailDialog: dialog,
                    detailScope: scope,
                  ),
                )
              : null,
          onDelete: editable
              ? () async {
                  final route = ModalRoute.of(dialog);
                  if (await _deleteMemory(dialog, event, scope) &&
                      dialog.mounted &&
                      route?.isCurrent == true) {
                    route?.navigator?.pop();
                  }
                }
              : null,
        );
      },
    );
  }

  Widget _ledgerEntryTile(
    OfflineLedgerPageRow row,
    bool expanded,
    VoidCallback toggle,
  ) {
    final display = row.display!;
    return WidgetsLedgerRecordTile.fromData(
      key: ValueKey(display.id),
      data: display,
      expanded: expanded,
      onToggle: toggle,
      onEdit: () => _openLedgerEntryEditor(row.source),
      onDelete: () => _deleteLedgerEntry(display),
    );
  }

  Widget _memoryTimeline(AppLocalizations loc) => ListenableBuilder(
    listenable: _memory,
    builder: (context, _) {
      final search = _memory.memorySearchPanel(() {
        final visit = _memoryViewVisit;
        final scope = _ledgerRouteScope(
          () =>
              !_atHome &&
              _kind == OfflineRecordKind.memories &&
              identical(visit, _memoryViewVisit),
        );
        return (
          changes: Listenable.merge([
            scope.changes,
            _ledgerPages,
            _ledgerBrowse,
          ]),
          isCurrent: scope.isCurrent,
        );
      });
      final filter = search.filter;
      return LayoutBuilder(
        builder: (_, constraints) => Column(
          children: [
            WidgetsMemorySearchPanel(
              state: search,
              onToggle: _memory.toggleSearch,
              maxFilterHeight: constraints.maxHeight * .45,
              selectedCities: _memory.selectedCities,
              cities: _memory.cityCounts.keys,
              onSelectedCities: (cities) => setState(() {
                _memoryBrowse.reset();
                _memory.selectCities(cities);
              }),
              onClear: _memory.clear,
            ),
            Expanded(
              child: WidgetsMemoryResults(
                key: ValueKey(widget.profile),
                counts: _memory.cityCounts,
                total: _memory.totalMatches,
                selectedCity: _memory.selectedCity,
                onSelectedCity: _selectMemoryCity,
                scrollScope: (
                  widget.profile,
                  filter.keywords,
                  filter.startDate,
                  filter.endDate,
                  _memory.selectedCities,
                ),
                hasSnapshot: _memory.hasSnapshot,
                loading: _memory.loading,
                failed: _memory.error != null,
                onRetry: _memory.refresh,
                empty: _memory.events.isEmpty && !_memory.paging.hasMore,
                showMap: _memoryBrowse.showMap,
                onAdjust: _memory.openSearch,
                onClear: _memory.hasFilters ? _memory.clear : null,
                onAdd: _memory.loading ? null : () => _editMemory(null),
                list: WidgetsMemoryTimelineList(
                  key: const PageStorageKey('offline-memory-timeline'),
                  events: _memory.events,
                  footer: WidgetsMemoryPaging(
                    state: _memory.paging,
                    onLoadMore: _memory.loadMore,
                  ),
                  cardBuilder: (_, event) => _memoryCard(loc, event),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  void _selectMemoryCity(String? city) =>
      setState(() => _memoryBrowse.selectCity(city, _memory.selectCity));

  Widget _ledgerTotals(OfflineRecordKind kind, Map<String, dynamic> row) {
    final points = kind == OfflineRecordKind.points;
    final id = row['id'] as String;
    return WidgetsRecordTotals(
      accountId: id,
      accountName: parseStringValue(row['account']),
      kind: points
          ? RecordStatisticsKind.points
          : RecordStatisticsKind.accounting,
      currency: points
          ? null
          : parseOptionalStringValue(row['main_currency']) ??
                currencyList.first,
      revision: _controller.ledgerStatisticsRevision(kind, id),
      offline: _statistics,
    );
  }

  Widget _ledgerAccountCard(AppLocalizations loc, Map<String, dynamic> row) {
    final id = row['id'] as String;
    final kind = _kind;
    final name = parseStringValue(row['account']);
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    final images = _controller.accountImages(kind, id);
    return WidgetsLedgerAccountCard(
      key: ValueKey(id),
      title: name == widget.profile.account ? loc.accountDefault : name,
      points: !kind.needsCurrency,
      unit: kind.needsCurrency
          ? parseOptionalStringValue(row['main_currency']) ?? currencyList.first
          : loc.pointsUnit,
      onChangeImage: () => _changeLedgerImage(kind, id, name),
      onOpen: () => _controller.overviewOpening.run(
        isCurrent: () =>
            scope.isCurrent() &&
            _ledgerPages.page?.rows.any((item) => item.source['id'] == id) ==
                true,
        open: () async => _section(kind.child!, row),
      ),
      image: AccountImageTile(
        size: 64,
        capturePreviewTarget: _ledgerBrowse.capture,
        previewScope: (
          changes: Listenable.merge([
            scope.changes,
            _ledgerBrowse,
            _ledgerPages,
          ]),
          isCurrent: () =>
              scope.isCurrent() &&
              _ledgerPages.page?.rows.any((row) => row.source['id'] == id) ==
                  true,
        ),
        imageRevision: _controller.imageRevision(kind, id),
        name: name,
        loadThumbnail: images.thumbnail,
        loadImage: images.original,
      ),
      totals: _ledgerTotals(kind, row),
      actions: [
        if (kind.needsCurrency)
          LedgerCurrencyActionButton(
            accountName: name == widget.profile.account
                ? loc.accountDefault
                : name,
            currentCurrency: parseOptionalStringValue(row['main_currency']),
            scope: scope,
            save: (currency) =>
                _controller.switchAccountingCurrency(id, currency),
            refresh: () => _controller.refreshAfterAccountingCurrencyChange(
              id,
              pages: _ledgerPages,
              isCurrent: scope.isCurrent,
              refreshSummary: (id) => _home.refreshLedgerIfSelected(
                OfflineHomeSection.accounting,
                id,
              ),
            ),
          ),
        ListTile(
          title: Text(loc.edit),
          leading: const Icon(Icons.edit_outlined),
          onTap: () => _editLedgerAccount(kind, row),
        ),
        ListTile(
          title: Text(loc.delete),
          leading: Icon(
            Icons.delete_outline,
            color: Theme.of(context).colorScheme.error,
          ),
          onTap: () => _deleteAccount(
            id,
            name == widget.profile.account ? loc.accountDefault : name,
            category: ModelLedgerAccountCategory.normalize(row['category']),
            currency: kind.needsCurrency
                ? parseOptionalStringValue(row['main_currency'])
                : null,
          ),
        ),
      ],
    );
  }

  Future<void> _changeLedgerImage(
    OfflineRecordKind kind,
    String id,
    String name,
  ) async {
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    final browseCurrent = _ledgerBrowse.capture();
    bool current() =>
        scope.isCurrent() &&
        browseCurrent() &&
        _ledgerPages.page?.rows.any((row) => row.source['id'] == id) == true;
    final changed = await runLedgerAccountImageChange(
      context,
      name: name,
      scope: (
        changes: Listenable.merge([scope.changes, _ledgerBrowse, _ledgerPages]),
        isCurrent: current,
      ),
      save: _controller.accountImages(kind, id).save,
    );
    if (changed && current()) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final inLedgerEntry =
        widget._linkedEntry == null && !_atHome && _kind.isEntry;
    return PopScope(
      canPop: !inLedgerEntry,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_atHome && _kind.isEntry) _backFromEntry();
      },
      child: _buildShell(context, loc),
    );
  }

  Widget _buildShell(BuildContext context, AppLocalizations loc) {
    return AppShell(
      floatingActionButton: !_atHome && _kind.isLedger
          ? LedgerAccountAddButton(
              points: _kind == OfflineRecordKind.points,
              onPressed: _addLedgerAccount,
            )
          : null,
      bottomNavigationBar: !_atHome && _kind.isLedger
          ? WidgetsLedgerAccountCategoryBar(
              key: ValueKey(_kind),
              points: _kind == OfflineRecordKind.points,
              category: _ledgerCategory(_kind),
              onChanged: _chooseLedgerCategory,
            )
          : null,
      appBar: !_atHome && _kind.isEntry
          ? WidgetsLedgerDetailAppBar(
              accountName: parseStringValue(_parent?['account']),
              onBack: _backFromEntry,
              offlineAccount: widget.profile.account,
            )
          : MainPageBar(
              offlineAccount: widget.profile.account,
              bottom: !_atHome && _kind == OfflineRecordKind.memories
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(kToolbarHeight),
                      child: ListenableBuilder(
                        listenable: _memory,
                        builder: (context, _) => WidgetsMemoryToolbar(
                          nested: true,
                          onAdd: () => _editMemory(null),
                          canAdd: !_memory.loading,
                          onSearch: _memory.toggleSearch,
                          onRefresh: _memory.refresh,
                          isRefreshing: _memory.loading,
                          showMap: _memoryBrowse.showMap,
                          onToggleMap: () => setState(_memoryBrowse.toggleMap),
                          onExport: _exportMemories,
                          exportState: _deviceExport,
                        ),
                      ),
                    )
                  : null,
              pageSelector: PageSelectorControl(
                pages: _menu.where(_allowsPage).toList(growable: false),
                selectedPage: _atHome
                    ? PageType.home
                    : _pages.entries
                          .firstWhere(
                            (entry) => entry.value == (_kind.parent ?? _kind),
                          )
                          .key,
                onChanged: _openPage,
              ),
              accountAction: UserMenuButton(
                offlineLock: widget.access.lock,
                offlineStorageSettings: _openOfflineStorageSettings,
                offlineAccount: widget.profile.account,
                offlineFamilyHandbook:
                    widget.profile.allowsModule(OfflineProfile.familyHandbook)
                    ? () => openOfflineFamilyHandbook(
                        context,
                        widget.access,
                        widget.profile,
                      )
                    : null,
              ),
            ),
      body: Column(
        children: [
          if (_atHome)
            Expanded(child: _buildHome())
          else ...[
            if (_kind == OfflineRecordKind.calendar)
              Expanded(
                child: PageOfflineCalendar(
                  controller: _calendarController,
                  onCopy: (event, sourceScope) async {
                    await _copyLocalEvent(
                      OfflineRecordKind.calendar,
                      event,
                      sourceScope: sourceScope,
                    );
                  },
                  onAccounting: (event, dialog) => _openLinkedLedger(
                    OfflineRecordKind.calendar,
                    event.id,
                    OfflineRecordKind.accounting,
                    eventName: event.name,
                    eventDate: event.startDate,
                    sourceScope:
                        WidgetsRouteScope.maybeOf(dialog) ??
                        _ledgerRouteScope(
                          () => !_atHome && _kind == OfflineRecordKind.calendar,
                        ),
                    sourceDialog: dialog,
                  ),
                  onPoints: _pointsAllowed
                      ? (event, dialog) => _openLinkedLedger(
                          OfflineRecordKind.calendar,
                          event.id,
                          OfflineRecordKind.points,
                          eventName: event.name,
                          eventDate: event.startDate,
                          sourceScope:
                              WidgetsRouteScope.maybeOf(dialog) ??
                              _ledgerRouteScope(
                                () =>
                                    !_atHome &&
                                    _kind == OfflineRecordKind.calendar,
                              ),
                          sourceDialog: dialog,
                        )
                      : null,
                ),
              )
            else if (_kind == OfflineRecordKind.memories)
              Expanded(child: _memoryTimeline(loc))
            else
              Expanded(
                child: ListenableBuilder(
                  listenable: _ledgerPages,
                  builder: (context, _) {
                    final page = _ledgerPages.page;
                    final waiting = _ledgerPages.loading;
                    final failed = _ledgerPages.error != null;
                    final rows = page?.rows ?? const <OfflineLedgerPageRow>[];
                    final footer = _ledgerPages.accountFooter;
                    final viewportKey = _kind.isLedger
                        ? PageStorageKey(_ledgerPages.viewportRevision)
                        : ValueKey(_ledgerPages.viewportRevision);
                    if (_kind.isLedger) {
                      return WidgetsLedgerAccountOverview(
                        search: WidgetsAccountSearchField(
                          controller: _ledgerSearch,
                          hintText: loc.accountName,
                          onChanged: _searchLedger,
                          onClear: () => _applyLedgerSearch(''),
                        ),
                        loading: waiting,
                        failed: failed,
                        onRetry: _ledgerPages.retry,
                        viewportKey: viewportKey,
                        itemCount: rows.length,
                        searching: _filters.keyword.trim().isNotEmpty,
                        footer: footer,
                        onLoadMore: _ledgerPages.loadMore,
                        itemBuilder: (_, index) =>
                            _ledgerAccountCard(loc, rows[index].source),
                      );
                    }
                    final entryKind = _kind;
                    final entryAccount = _parent;
                    final linked = widget._linkedEntry;
                    final header = WidgetsLedgerDetailHeader(
                      linkedSource: linked == null
                          ? null
                          : (
                              event: linked.event,
                              accountName:
                                  _homeAccountName(
                                    parseOptionalStringValue(
                                      entryAccount?['account'],
                                    ),
                                  ) ??
                                  '',
                            ),
                      periodSummary: WidgetsLedgerPeriodSummary(
                        points: !entryKind.needsCurrency,
                        totals: page?.totals,
                        currency: entryKind.needsCurrency
                            ? parseOptionalStringValue(
                                    entryAccount?['main_currency'],
                                  ) ??
                                  currencyList.first
                            : null,
                      ),
                      summary: _parent == null
                          ? null
                          : _ledgerTotals(_kind.parent!, _parent!),
                      datePicker: WidgetsRecordDateTimePicker(
                        value: _newEntryDate.value,
                        enabled: !_entryOpening.isOpening,
                        captureScope: () {
                          final scope = _ledgerRouteScope(
                            () =>
                                !_atHome &&
                                _kind == entryKind &&
                                identical(_parent, entryAccount),
                          );
                          return (
                            changes: Listenable.merge([
                              scope.changes,
                              _ledgerPages,
                            ]),
                            isCurrent: scope.isCurrent,
                          );
                        },
                        onChanged: (value) {
                          if (!_entryOpening.isOpening) {
                            setState(() => _newEntryDate.select(value));
                          }
                        },
                      ),
                      onManualEntry: _openLedgerEntryEditor,
                      openingManualEntry: _entryOpening.isOpening,
                      filters: _recordExplorer(),
                      loading: waiting,
                      failed: failed,
                      empty: rows.isEmpty,
                      filtered: _filters.hasFilters,
                      onRetry: _ledgerPages.retry,
                    );
                    return WidgetsLedgerListViewport(
                      key: viewportKey,
                      slivers: [
                        SliverToBoxAdapter(child: header),
                        WidgetsLedgerRecordSliver(
                          recordCount: rows.length,
                          recordIdAt: (index) => rows[index].display!.id,
                          groupAt: (index) => rows[index].display!.dayGroup,
                          recordBuilder: (_, index, expanded, toggle) =>
                              _ledgerEntryTile(rows[index], expanded, toggle),
                          footer: footer,
                          onLoadMore: _ledgerPages.loadMore,
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ],
      ),
    );
  }
}
