import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_offline_event_reference.dart';
import 'package:life_pilot/memory_trace/widgets_memory_export_scope.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_account_lookup.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/app_shell.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/page_auth_check.dart';
import 'package:life_pilot/calendar/page_offline_calendar.dart';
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
import 'package:life_pilot/local_storage/widgets_data_storage_choice.dart';
import 'package:life_pilot/local_storage/widgets_data_storage_settings.dart';
import 'package:life_pilot/local_storage/widgets_device_data_actions.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/event/widgets_event_editor_flow.dart';
import 'package:life_pilot/event/widgets_event_deletion.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/widgets_memory_results.dart';
import 'package:life_pilot/memory_trace/widgets_memory_toolbar.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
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
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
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
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/widgets/widgets_export_feedback.dart';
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
  final _imageRevisions = <(OfflineRecordKind, String), int>{};
  final _ledgerCategories = <OfflineRecordKind, AccountCategory>{};
  AccountCategory _ledgerCategory(OfflineRecordKind kind) =>
      _ledgerCategories[kind] ?? AccountCategory.personal;
  OfflineRecordKind _kind = OfflineRecordKind.calendar;
  bool _atHome = true;
  Object _memoryViewVisit = Object();
  bool _homeScheduleExpanded = true;
  bool _memoryShowMap = false;
  ControllerOfflineCalendar? _calendar;
  final _homeLedgerKeys = {
    OfflineRecordKind.accounting: GlobalKey(),
    OfflineRecordKind.points: GlobalKey(),
  };
  final _homeScheduleKey = GlobalKey();
  final _ledgerSearch = TextEditingController();
  final _filters = ControllerLedgerFilters();
  final _newEntryDate = ModelLedgerEntryDate();
  late final _ledgerPages = ControllerLedgerPagination<Map<String, dynamic>>(
    canRead: () => identical(widget.access.active, widget.profile),
    accessChanges: widget.access,
  );
  late final _home = ControllerOfflineHome.forRecords(_controller);
  Map<String, dynamic>? _parent;
  bool _entryReturnHome = false;
  bool _entryChanged = false;
  ({
    OfflineRecordKind kind,
    LedgerExplorerPage<Map<String, dynamic>>? page,
    ({Object viewport, bool requestedMore}) navigation,
    TextEditingValue search,
    String appliedSearch,
  })?
  _returnOverview;
  final _entryOpening = ControllerLedgerEntryOpening();
  bool _openingMemory = false;
  late final _deviceExport = ControllerOfflineExport(
    widget.access,
    widget.profile,
  );

  Future<void> _loadLedger({
    LedgerExplorerPage<Map<String, dynamic>>? restored,
    ({Object viewport, bool requestedMore})? restoredNavigation,
    String? deletedAccountId,
  }) {
    final kind = _kind;
    final parentId = _parent?['id'] as String?;
    final loc = AppLocalizations.of(context)!;
    final filter = _filters.query(
      categories: _kind.isEntry ? _entryCategories : const [],
      label: (key) => RecordCategories.label(loc, key),
      currency: _kind.isEntry && _kind.needsCurrency
          ? parseOptionalStringValue(_parent?['main_currency']) ??
                currencyList.first
          : null,
    );
    final category = kind.isLedger ? _ledgerCategory(kind) : null;
    final scope = (
      kind,
      parentId,
      category,
      filter.normalizedKeyword,
      filter.category,
      filter.currency,
      filter.positive,
      (filter.categoryKeys.toList()..sort()).join(','),
    );
    return _ledgerPages.start(
      (offset) => _controller.readLedgerPage(
        kind,
        parentId: parentId,
        offset: offset,
        accountCategory: category,
        filter: filter,
      ),
      scope: scope,
      restored: restored,
      restoredNavigation: restoredNavigation,
      wasDeleted: deletedAccountId == null
          ? null
          : (row) => row['id'] == deletedAccountId,
    );
  }

  Iterable<String> get _entryCategories => _kind.needsCurrency
      ? RecordCategories.accounting
      : RecordCategories.points;

  void _section(OfflineRecordKind kind, [Map<String, dynamic>? parent]) {
    if (!widget.profile.allowsResource(kind.resource)) return;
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
      _entryReturnHome = kind.isEntry && _atHome;
      _atHome = false;
      _memoryShowMap = false;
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
    if (_entryReturnHome) {
      final changedLedger = _entryChanged ? _kind.parent : null;
      _showHome();
      if (changedLedger != null) _reloadHomeLedger(changedLedger);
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
    _memoryViewVisit = Object();
    _filters.cancelPending();
    setState(() {
      _atHome = true;
      _entryChanged = false;
      _entryReturnHome = false;
      _returnOverview = null;
      _ledgerPages.clear();
    });
  }

  Widget _buildHome() => ListenableBuilder(
    listenable: _home,
    builder: (context, _) {
      final data = _home.summary;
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
            onAccountingQuickAdd: () =>
                _quickAdd(OfflineRecordKind.accounting, data?.accounting),
            onPointsQuickAdd: _pointsAllowed
                ? () => _quickAdd(OfflineRecordKind.points, data?.points)
                : null,
          ),
          if (data != null && overview.scheduleReady)
            TodayScheduleCard(
              key: _homeScheduleKey,
              isExpanded: _homeScheduleExpanded,
              onExpansionChanged: (value) {
                setState(() => _homeScheduleExpanded = value);
              },
              events: data.events,
              isLoading: _home.loading(OfflineHomeSection.schedule),
              hasLoadFailed: _home.failed(OfflineHomeSection.schedule),
              onRetry: () => _home.refresh(OfflineHomeSection.schedule),
              accountingAvailable: data.accounting != null,
              pointsAvailable: _pointsAllowed && data.points != null,
              memoryAvailable: widget.profile.allowsResource(
                OfflineRecordKind.memories.resource,
              ),
              onComplete: (event) => _completeHomeEvent(event, data),
              onOpenCalendar: () => _openPage(PageType.personalEvent),
              referenceActions: (event) =>
                  WidgetsOfflineEventReference.schedule(
                    city: event.city,
                    location: event.location,
                    url: event.masterUrl,
                  ),
            )
          else
            _homeScheduleStatus(),
          _homeLedger(OfflineRecordKind.accounting, data),
          if (_pointsAllowed) _homeLedger(OfflineRecordKind.points, data),
        ],
      );
    },
  );

  Widget _homeScheduleStatus() {
    final loc = AppLocalizations.of(context)!;
    const section = OfflineHomeSection.schedule;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_home.loading(section)) const LinearProgressIndicator(),
        if (_home.failed(section))
          DashboardLoadFailure(
            sectionLabel: loc.todaySchedule,
            onRetry: () => _home.refresh(section),
          ),
      ],
    );
  }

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

  void _reloadHomeLedger(OfflineRecordKind kind) =>
      unawaited(_home.refresh(_homeLedgerSection(kind)));

  Widget _homeLedger(OfflineRecordKind kind, OfflineHomeSummary? home) {
    final points = kind == OfflineRecordKind.points;
    final account = points ? home?.points : home?.accounting;
    final section = _homeLedgerSection(kind);
    final state = _home.ledgerCard(section);
    final id = state.accountId;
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
      selectedAccountId: id,
      selectedAccountName: _homeAccountName(account),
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
              if (account == null) {
                _section(kind);
              } else {
                _section(kind.child!, account);
              }
            },
      onQuickAdd: switching ? null : () => unawaited(_quickAdd(kind, account)),
      onRetrySummary: () => _home.refresh(section),
      onRetryPreview: () => _home.retryLedgerPreview(section),
      totals: id == null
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

  String? _homeAccountName(Map<String, dynamic>? account) {
    final name = parseOptionalStringValue(account?['account']);
    return name == widget.profile.account
        ? AppLocalizations.of(context)!.accountDefault
        : name;
  }

  void _showHomeSchedule() {
    setState(() => _homeScheduleExpanded = true);
    revealDashboardSection(_homeScheduleKey, isCurrent: _hasCurrentHomeView);
  }

  Future<void> _completeHomeEvent(
    CalendarEvent event,
    OfflineHomeSummary home,
  ) async {
    final scope = _ledgerRouteScope(() => _atHome);
    final notifications = context.read<ControllerNotification?>();
    final accountingId = parseOptionalStringValue(home.accounting?['id']);
    final allowPoints = _pointsAllowed;
    final pointsId = allowPoints
        ? parseOptionalStringValue(home.points?['id'])
        : null;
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
      accountingAccountName: _homeAccountName(home.accounting),
      accountingCurrency: home.currency,
      pointAccountName: _homeAccountName(home.points),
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
    if (scope.isCurrent()) {
      unawaited(_home.refreshAfterCompletion(result));
    }
    final reminderUpdated =
        !result.scheduleSaved ||
        notifications == null ||
        await ControllerDashboardEventCompletion.cancelCompletedReminder(
          () async {
            await notifications.initialize();
            return (await notifications.cancelAllEventReminders(
              eventId: event.id,
            )).success;
          },
        );
    if (scope.isCurrent()) {
      showEventCompletionFeedback(
        context,
        result.withReminderFailure(!reminderUpdated),
      );
    }
  }

  Future<void> _quickAdd(
    OfflineRecordKind kind,
    Map<String, dynamic>? account,
  ) => _home.quickEntry.runForLedger(
    points: kind == OfflineRecordKind.points,
    open: () => _openQuickAdd(kind, account),
  );

  RouteViewScope _ledgerRouteScope([bool Function()? isInView]) {
    final access = widget.access;
    final profile = widget.profile;
    return (
      changes: access,
      isCurrent: () =>
          mounted &&
          identical(access.active, profile) &&
          profile.validAt(DateTime.now()) &&
          (isInView?.call() ?? true),
    );
  }

  Future<void> _openQuickAdd(
    OfflineRecordKind kind,
    Map<String, dynamic>? account,
  ) async {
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
      var target = account;
      if (target != null) {
        final chosen = await _controller.explicitHomeLedgerId(kind);
        if (!isCurrent()) return;
        if (chosen != target['id']) target = null;
      }
      if (target == null) {
        final choice = await pickDashboardAccountForEntry(
          context,
          loadAccounts: _deviceAccountLoader(kind),
          isCurrent: isCurrent,
          scope: scope,
        );
        if (choice == null || !isCurrent()) return;
        target = {'id': choice.id};
      }
      if (!mounted || !isCurrent()) return;
      final id = parseStringValue(target['id']);
      if (id.isEmpty) return;
      final current = await resolveHomeQuickAccount(
        context,
        scope: scope,
        read: () => _controller.readQuickEntryAccount(kind, id),
      );
      if (current == null || !isCurrent()) return;
      await _editLedgerEntry(kind.child!, current, id, null, homeScope: scope);
    } catch (_) {
      if (isCurrent()) {
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.accountListLoadFailed)));
      }
    }
  }

  void _searchLedger(String text) =>
      _filters.debounce(text, () => _applyLedgerSearch(text));

  Widget _recordExplorer() {
    final points = !_kind.needsCurrency;
    final currency = points
        ? ''
        : parseOptionalStringValue(_parent?['main_currency']) ??
              currencyList.first;
    return WidgetsLedgerRecordFilters(
      searchController: _ledgerSearch,
      points: points,
      category: _filters.category,
      direction: _filters.positive,
      onDirectionSelected: (value) {
        _filters.positive = value;
        unawaited(_loadLedger());
      },
      onSearchChanged: _searchLedger,
      onCategorySelected: (value) {
        _filters.category = value;
        unawaited(_loadLedger());
      },
      totals: _ledgerPages.page?.totals,
      currency: currency,
    );
  }

  Future<void> _exportDevice({bool memoriesOnly = false}) async {
    final loc = AppLocalizations.of(context)!;
    final exporter = context.read<ServiceExportPlatform>();
    if (memoriesOnly) {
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
          changes: Listenable.merge([scope.changes, _ledgerPages]),
          isCurrent: scope.isCurrent,
        ),
        export: () => _deviceExport.export(
          exporter: exporter,
          loc: loc,
          memoriesOnly: true,
        ),
      );
      return;
    }
    final result = await _deviceExport.export(exporter: exporter, loc: loc);
    if (!mounted || !identical(widget.access.active, widget.profile)) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(fileExportMessage(loc, result))));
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
                titleInAppBar: true,
                choice: const DataStorageChoice.deviceOnly(),
                actions: DeviceDataActions(
                  exportState: _deviceExport,
                  onExport: _exportDevice,
                  cleanup: SubscriptionDataCleanup(
                    dateOnly: true,
                    offlineController: controller,
                    onOfflineCommitted: (changed) {
                      if (mounted &&
                          changed.contains(PersonalCleanupModule.memories)) {
                        _memory.invalidateAfterCleanup();
                      }
                    },
                    onOfflineRefresh: _refreshAfterOfflineCleanup,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<Set<PersonalCleanupModule>> _refreshAfterOfflineCleanup(
    Set<PersonalCleanupModule> modules,
  ) {
    bool current() =>
        mounted &&
        identical(widget.access.active, widget.profile) &&
        widget.profile.validAt(DateTime.now());
    return collectFailedCleanupRefreshes(modules, (module) async {
      if (!current()) return false;
      switch (module) {
        case PersonalCleanupModule.calendar:
          final calendar = _calendar;
          final visible = !_atHome && _kind == OfflineRecordKind.calendar;
          const section = OfflineHomeSection.schedule;
          final results = await Future.wait<bool>([
            if (calendar != null)
              calendar.refreshAfterCleanup(visible: visible),
            _home.refresh(section).then((_) => !_home.failed(section)),
          ]);
          return current() && results.every((ok) => ok);
        case PersonalCleanupModule.accounting:
        case PersonalCleanupModule.points:
          final (section, kind) = module == PersonalCleanupModule.accounting
              ? (OfflineHomeSection.accounting, OfflineRecordKind.accounting)
              : (OfflineHomeSection.points, OfflineRecordKind.points);
          _controller.invalidateLedgerModuleStatistics(kind);
          bool visible() => !_atHome && (_kind == kind || _kind.parent == kind);
          final results = await Future.wait<bool>([
            if (visible())
              _loadLedger().then(
                (_) => !visible() || _ledgerPages.error == null,
              ),
            _home.refresh(section).then((_) => !_home.failed(section)),
          ]);
          return current() && results.every((ok) => ok);
        case PersonalCleanupModule.memories:
          if (_atHome || _kind != OfflineRecordKind.memories) return true;
          await _memory.refresh();
          return current() &&
              (_atHome ||
                  _kind != OfflineRecordKind.memories ||
                  _memory.error == null);
        case PersonalCleanupModule.games:
          return true;
      }
    });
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

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final kind = _kind;
    final parent = _parent;
    final id = row?['id'] as String?;
    final parentId = parent?['id'] as String?;
    if (kind == OfflineRecordKind.memories) {
      await _editMemory(id);
      return;
    }
    if (kind.isEntry) {
      if (parentId != null) {
        await _editLedgerEntry(kind, parent!, parentId, id, visibleRow: row);
      }
      return;
    }
    if (!kind.isLedger) return;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    AccountCategory? createdCategory;
    final saved = id != null
        ? await showLedgerAccountIdentityEditor(
            context,
            name: parseStringValue(row?['account']),
            category: parseStringValue(row?['category']),
            points: kind == OfflineRecordKind.points,
            scope: scope,
            onSave: (draft) => _controller.editLedgerIdentity(
              kind,
              id,
              name: draft.name,
              category: draft.category,
            ),
          )
        : await showProtectedDialog<bool>(
            context: context,
            scope: scope,
            builder: (_) => WidgetsLedgerAccountForm(
              category: _ledgerCategory(kind),
              isPoints: kind == OfflineRecordKind.points,
              editCategory: true,
              editCurrency: kind.needsCurrency,
              onSave: (draft) async {
                if (!scope.isCurrent()) {
                  throw StateError('Account scope changed');
                }
                await _controller.save(kind, {
                  'account': draft.name,
                  'category': draft.category.name,
                  if (kind.needsCurrency) 'main_currency': draft.currency,
                });
                createdCategory = draft.category;
              },
            ),
          );
    if (saved == true &&
        mounted &&
        _kind == kind &&
        identical(widget.access.active, widget.profile)) {
      if (createdCategory case final category?) {
        _ledgerCategories[kind] = category;
        _ledgerSearch.clear();
        _filters.applyKeyword('');
      }
      unawaited(_loadLedger());
    }
  }

  void _chooseLedgerCategory(AccountCategory category) {
    if (!_kind.isLedger || _ledgerCategory(_kind) == category) return;
    setState(() {
      _ledgerCategories[_kind] = category;
      _loadLedger();
    });
  }

  Future<void> _editMemory(
    String? id, {
    EventItem? existing,
    BuildContext? detailDialog,
  }) async {
    if (_openingMemory) return;
    _openingMemory = true;
    try {
      bool current() =>
          mounted &&
          (detailDialog?.mounted ?? true) &&
          _kind == OfflineRecordKind.memories &&
          identical(widget.access.active, widget.profile) &&
          widget.profile.validAt(DateTime.now());
      final detail = id == null || existing != null
          ? null
          : await _controller.readEventDetail(OfflineRecordKind.memories, id);
      if (!current()) return;
      await openEventEditor(
        detailDialog ?? context,
        builder: (_) => PageMemoryAdd.offline(
          offlineOwner: widget.profile.account,
          saveOffline: _controller.saveMemory,
          existingEvent: existing ?? detail,
          isCurrent: current,
        ),
        scope: (changes: widget.access, isCurrent: current),
        closeSource: detailDialog == null
            ? null
            : () => Navigator.of(detailDialog).pop(),
        onSaved: (_) => _memory.refresh(),
      );
    } catch (_) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
    } finally {
      _openingMemory = false;
    }
  }

  Future<Map<String, dynamic>?> _readLedgerEditDraft(
    OfflineRecordKind kind, {
    required String accountId,
    required String id,
    required RouteViewScope scope,
    required Map<String, dynamic>? visibleRow,
  }) async {
    while (mounted && scope.isCurrent()) {
      try {
        return await _controller.ledgerEntryDraft(
          kind,
          accountId: accountId,
          id: id,
          visibleRow: visibleRow,
        );
      } catch (_) {
        if (!mounted || !scope.isCurrent()) return null;
        final loc = AppLocalizations.of(context)!;
        final retry = await showProtectedDialog<bool>(
          context: context,
          scope: scope,
          builder: (dialog) => AlertDialog(
            content: Text(loc.dashboardLoadFailed),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(loc.retry),
              ),
            ],
          ),
        );
        if (retry != true) return null;
      }
    }
    return null;
  }

  Future<void> _editLedgerEntry(
    OfflineRecordKind kind,
    Map<String, dynamic> parent,
    String accountId,
    String? id, {
    RouteViewScope? homeScope,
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
            : await _readLedgerEditDraft(
                kind,
                accountId: accountId,
                id: id,
                scope: scope,
                visibleRow: visibleRow,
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
      Future<void> save(Map<String, Object?> fields) {
        if (!scope.isCurrent()) throw StateError('Account scope changed');
        return _controller.save(
          kind,
          {...fields, if (source != null) 'event_id': source.id},
          id: id,
          parentId: accountId,
        );
      }

      final currency = parseOptionalStringValue(parent['main_currency']);
      final saved = switch (kind) {
        OfflineRecordKind.accountingEntry => await showAccountingRecordDialog(
          context,
          id == null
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
          scope: scope,
          onSave: (value) =>
              save(ModelOfflineLedgerEntry.accountingFields(value)),
        ),
        OfflineRecordKind.pointsEntry => await showPointRecordDialog(
          context,
          id == null
              ? ModelOfflineLedgerEntry.newPoints(draft, date: now)
              : ModelOfflineLedgerEntry.points(draft, now: now),
          isNew: id == null,
          scope: scope,
          onSave: (value) => save(ModelOfflineLedgerEntry.pointsFields(value)),
        ),
        _ => null,
      };
      if (saved != null && scope.isCurrent() && fromHome) {
        _reloadHomeLedger(kind.parent!);
      } else if (saved != null && scope.isCurrent()) {
        _entryChanged = true;
        widget._linkedEntry?.onChanged();
        _newEntryDate.didSave(created: id == null);
        unawaited(_loadLedger());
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

  Future<void> _deleteAccount(String id, String name) async {
    final kind = _kind;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    final deleted = await runLedgerAccountDeletion(
      context,
      name: name,
      isCurrent: scope.isCurrent,
      scope: scope,
      remove: () => _controller.delete(kind, id),
    );
    if (deleted && scope.isCurrent()) {
      unawaited(_loadLedger(deletedAccountId: id));
    }
  }

  Future<void> _deleteLedgerEntry(String id) async {
    final kind = _kind;
    final parent = _parent;
    final scope = _ledgerRouteScope(
      () => !_atHome && _kind == kind && identical(_parent, parent),
    );
    bool current() => scope.isCurrent();
    final deleted = await runLedgerRecordDeletion(
      context,
      scope: scope,
      isCurrent: current,
      remove: () async {
        await _controller.delete(kind, id);
        return true;
      },
    );
    if (deleted && current()) {
      _entryChanged = true;
      widget._linkedEntry?.onChanged();
      unawaited(_loadLedger(deletedAccountId: id));
    }
  }

  Future<bool> _deleteMemory(
    BuildContext source,
    String id,
    String name,
  ) async {
    final scope = _ledgerRouteScope(
      () => !_atHome && _kind == OfflineRecordKind.memories,
    );
    final deleted = await runEventDeletion(
      source,
      name: name,
      scope: scope,
      remove: () => _controller.delete(OfflineRecordKind.memories, id),
    );
    if (deleted && scope.isCurrent()) await _memory.refresh();
    return deleted && scope.isCurrent();
  }

  Widget _memoryCard(AppLocalizations loc, EventItem event) =>
      WidgetsMemoryCard(
        eventViewModel: EventViewModel.buildEventViewModel(
          event: event,
          parentLocation: '',
          canDelete: true,
          showSubEvents: false,
          loc: loc,
          tableName: TableNames.memoryTrace,
        ),
        offline: true,
        onOpenMap: null,
        onOpenLink: null,
        onTap: () => _openMemory(event.id),
        onCopy: () {
          unawaited(_copyLocalEvent(OfflineRecordKind.memories, event.id));
        },
        onAccounting: () {
          unawaited(
            _openLinkedLedger(
              OfflineRecordKind.memories,
              event.id,
              OfflineRecordKind.accounting,
              eventName: event.name,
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
                  ),
                );
              }
            : null,
        showSubEvents: false,
        onEdit: () => _editMemory(event.id),
        onDelete: () => _deleteMemory(context, event.id, event.name),
      );

  Future<EventCopyResult?> _copyLocalEvent(
    OfflineRecordKind sourceKind,
    String eventId, {
    EventItem? source,
  }) async {
    final loc = AppLocalizations.of(context)!;
    final scope = _ledgerRouteScope(() => _kind == sourceKind);
    final isCurrent = scope.isCurrent;
    try {
      final result = await runEventCopyFlow(
        context: context,
        account: widget.profile.account,
        destinations: [
          for (final destination in const [
            EventCopyDestination.calendar,
            EventCopyDestination.memory,
          ])
            if (widget.profile.allowsResource(destination.tableName))
              destination,
        ],
        scope: scope,
        loadSource: () async =>
            source ?? await _controller.readEventDetail(sourceKind, eventId),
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
              saveOffline: calendar.save,
              templateEvent: template,
            ),
            dispose: null,
          );
        },
      );
      if (result?.destination == EventCopyDestination.calendar && isCurrent()) {
        await _calendarController.publishSavedEvent(result!.event);
      } else if (result?.destination == EventCopyDestination.memory &&
          sourceKind == OfflineRecordKind.memories &&
          isCurrent()) {
        await _memory.refresh();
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
                name: _homeAccountName({'account': row.name}) ?? '',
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
    BuildContext? sourceDialog,
  }) async {
    final access = widget.access;
    final profile = widget.profile;
    final entryKind = ledger.child!;
    bool current() =>
        mounted &&
        (sourceDialog?.mounted ?? true) &&
        _kind == sourceKind &&
        identical(access.active, profile) &&
        profile.validAt(DateTime.now()) &&
        (ledger != OfflineRecordKind.points || _pointsAllowed) &&
        profile.allowsResource(ledger.resource) &&
        profile.allowsResource(entryKind.resource);
    if (!current()) return;
    final loc = AppLocalizations.of(context)!;
    try {
      final changedAccount = await openLinkedLedgerDetail<Map<String, dynamic>>(
        context: sourceDialog ?? context,
        scope: (changes: access, isCurrent: current),
        findAccount: () => _controller.linkedLedger(ledger, eventId),
        pickAccount: () => showLinkedLedgerPicker<Map<String, dynamic>>(
          sourceDialog ?? context,
          points: ledger == OfflineRecordKind.points,
          load: (category, search, offset, limit) => _controller.readLedgerRows(
            ledger,
            accountCategory: category,
            ledgerSearch: search,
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
          idOf: (row) => parseStringValue(row['id']),
          nameOf: (row) => _homeAccountName(row) ?? '',
          scope: (changes: access, isCurrent: current),
        ),
        confirmAccess: () => access.confirmActive(profile),
        buildDetail: (_, account, markChanged) => PageOfflineWorkspace._linked(
          access: access,
          profile: profile,
          entry: (
            kind: entryKind,
            account: account,
            event: ModelLinkedEntryDraft(id: eventId, name: eventName),
            onChanged: markChanged,
          ),
        ),
      );
      final selected = ledger == OfflineRecordKind.points
          ? _home.summary?.points
          : _home.summary?.accounting;
      final changedId = parseOptionalStringValue(changedAccount?['id']);
      if (changedId != null && current()) {
        _controller.invalidateLedgerStatistics(ledger, changedId);
        if (selected?['id'] == changedId) _reloadHomeLedger(ledger);
      }
    } catch (_) {
      if (current()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
      }
    }
  }

  Future<void> _openMemory(String id) {
    final scope = _ledgerRouteScope(
      () =>
          _kind == OfflineRecordKind.memories &&
          widget.profile.allowsResource(OfflineRecordKind.memories.resource),
    );
    return showMemoryDetails(
      context: context,
      scope: scope,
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
            () =>
                _copyLocalEvent(OfflineRecordKind.memories, id, source: event),
          ),
          onEdit: editable
              ? () => unawaited(
                  _editMemory(id, existing: event, detailDialog: dialog),
                )
              : null,
          onDelete: editable
              ? () async {
                  final route = ModalRoute.of(dialog);
                  if (await _deleteMemory(dialog, id, event.name) &&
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

  Widget _ledgerEntryTile(Map<String, dynamic> row) {
    final date = tryParseDateTimeValue(row['date'], toLocal: true);
    final id = row['id'] as String;
    return WidgetsLedgerRecordTile(
      key: ValueKey(id),
      description: parseStringValue(row['description']),
      date: date,
      primaryCategory: parseStringValue(
        row['primary_category'],
        fallback: RecordCategories.uncategorized,
      ),
      value: tryParseNumValue(row['value']),
      points: _kind == OfflineRecordKind.pointsEntry,
      currency: parseOptionalStringValue(row['currency']),
      onEdit: () => _edit(row),
      onDelete: () => _deleteLedgerEntry(id),
    );
  }

  void _showMemoryCity(String? city) {
    if (_memoryShowMap) setState(() => _memoryShowMap = false);
    _memory.selectCity(city);
  }

  Widget _memoryTimeline(AppLocalizations loc) => ListenableBuilder(
    listenable: _memory,
    builder: (context, _) {
      final filter = _memory.search.searchFilter;
      return Column(
        children: [
          if (_memory.search.showSearchPanel)
            buildEventSearchPanel(
              loc: loc,
              captureDateScope: () {
                final scope = _ledgerRouteScope(
                  () =>
                      !_atHome &&
                      _kind == OfflineRecordKind.memories &&
                      _memory.search.showSearchPanel,
                );
                return (
                  changes: Listenable.merge([
                    scope.changes,
                    _memory,
                    _ledgerPages,
                  ]),
                  isCurrent: scope.isCurrent,
                );
              },
              filter: filter,
              textController: _memory.textController,
              showDate: true,
              onChanged: _memory.changeKeywords,
              onSubmitted: _memory.submitKeywords,
              onRemoveTag: _memory.removeTag,
              onStart: _memory.updateStart,
              onEnd: _memory.updateEnd,
            ),
          Expanded(
            child: WidgetsMemoryResults(
              key: ValueKey(widget.profile),
              counts: _memory.cityCounts,
              total: _memory.totalMatches,
              selectedCity: _memory.selectedCity,
              onSelectedCity: _showMemoryCity,
              scrollScope: (
                widget.profile,
                filter.keywords,
                filter.startDate,
                filter.endDate,
                _memory.selectedCity,
              ),
              hasSnapshot: _memory.hasSnapshot,
              loading: _memory.loading,
              failed: _memory.error != null,
              onRetry: _memory.refresh,
              empty: _memory.events.isEmpty && !_memory.paging.hasMore,
              showMap: _memoryShowMap,
              onClear: _memory.hasFilters ? _memory.clear : null,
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
      );
    },
  );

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
    final imageKey = (kind, id);
    final access = widget.access;
    final profile = widget.profile;
    final scope = _ledgerRouteScope(() => !_atHome && _kind == kind);
    String? pendingCurrency;
    return WidgetsLedgerAccountCard(
      key: ValueKey(id),
      title: name == widget.profile.account ? loc.accountDefault : name,
      onOpen: () => _section(kind.child!, row),
      image: AccountImageTile(
        previewScope: (
          changes: access,
          isCurrent: () =>
              identical(access.active, profile) &&
              profile.validAt(DateTime.now()),
        ),
        key: ValueKey((imageKey, _imageRevisions[imageKey])),
        name: name,
        loadThumbnail: () =>
            _controller.readLedgerImage(kind, id, thumbnail: true),
        loadImage: () =>
            _controller.readLedgerImage(kind, id, thumbnail: false),
        changeImage: () => _changeLedgerImage(kind, id),
      ),
      totals: _ledgerTotals(kind, row),
      actions: [
        if (kind.needsCurrency)
          LedgerCurrencyActionButton(
            scope: scope,
            isCurrent: scope.isCurrent,
            save: (currency) async {
              final changed = await _controller.switchAccountingCurrency(
                id,
                currency,
              );
              if (changed) pendingCurrency = currency;
              return changed;
            },
            refresh: () async {
              if (!scope.isCurrent()) return;
              if (pendingCurrency case final currency?) {
                await _ledgerPages.reconcileVisibleRows(
                  (row) => row['id'] == id
                      ? {...row, 'main_currency': currency}
                      : row,
                );
                pendingCurrency = null;
              }
              if (scope.isCurrent()) await _refreshLedgerCurrencySummary(id);
            },
          ),
        LedgerAccountEditButton(onPressed: () => _edit(row)),
        IconButton(
          tooltip: loc.delete,
          icon: const Icon(Icons.delete),
          color: Colors.redAccent,
          onPressed: () => _deleteAccount(id, name),
        ),
      ],
    );
  }

  Future<void> _refreshLedgerCurrencySummary(String id) async {
    if (_home.summary?.accounting?['id'] == id) {
      await _home.refresh(OfflineHomeSection.accounting);
      if (_home.failed(OfflineHomeSection.accounting)) {
        throw StateError('Cannot refresh local accounting summary');
      }
    }
  }

  Future<void> _changeLedgerImage(OfflineRecordKind kind, String id) async {
    final current = _ledgerRouteScope(
      () => !_atHome && _kind == kind,
    ).isCurrent;
    final changed = await runLedgerAccountImageChange(
      isCurrent: current,
      save: (picked) async {
        final bytes = await picked.readAsBytes();
        if (current()) await _controller.saveLedgerImage(kind, id, bytes);
      },
    );
    if (changed && current()) {
      setState(
        () =>
            _imageRevisions.update((kind, id), (v) => v + 1, ifAbsent: () => 1),
      );
    }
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
              onPressed: () => _edit(),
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
                          onAdd: () => _edit(),
                          canAdd: !_memory.loading,
                          onSearch: _memory.toggleSearch,
                          onRefresh: _memory.refresh,
                          isRefreshing: _memory.loading,
                          showMap: _memoryShowMap,
                          onToggleMap: () =>
                              setState(() => _memoryShowMap = !_memoryShowMap),
                          onExport: () => _exportDevice(memoriesOnly: true),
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
                  onCopy: (event) =>
                      _copyLocalEvent(OfflineRecordKind.calendar, event.id),
                  onAccounting: (event, dialog) => _openLinkedLedger(
                    OfflineRecordKind.calendar,
                    event.id,
                    OfflineRecordKind.accounting,
                    eventName: event.name,
                    sourceDialog: dialog,
                  ),
                  onPoints: _pointsAllowed
                      ? (event, dialog) => _openLinkedLedger(
                          OfflineRecordKind.calendar,
                          event.id,
                          OfflineRecordKind.points,
                          eventName: event.name,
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
                    final rows = page?.rows ?? const <Map<String, dynamic>>[];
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
                        footer: footer,
                        onLoadMore: _ledgerPages.loadMore,
                        itemBuilder: (_, index) =>
                            _ledgerAccountCard(loc, rows[index]),
                      );
                    }
                    final entryKind = _kind;
                    final entryAccount = _parent;
                    final header = WidgetsLedgerDetailHeader(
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
                      onManualEntry: () => _edit(),
                      openingManualEntry: _entryOpening.isOpening,
                      filters: _recordExplorer(),
                      loading: waiting,
                      failed: failed,
                      empty: rows.isEmpty,
                      onRetry: _ledgerPages.retry,
                    );
                    return WidgetsLedgerListViewport(
                      key: viewportKey,
                      slivers: [
                        SliverToBoxAdapter(child: header),
                        buildLedgerRecordSliver(
                          recordCount: rows.length,
                          recordBuilder: (_, index) =>
                              _ledgerEntryTile(rows[index]),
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
