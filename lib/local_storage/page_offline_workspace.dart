import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/pages/home/controller_dashboard_event_completion.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:intl/intl.dart';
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
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_preview.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_sheet.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_feedback.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_result.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/income_expense_summary_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/point_summary_card.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/model_ledger_entry_date.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/subscription/controller_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/repository_personal_date_cleanup.dart';
import 'package:life_pilot/subscription/widgets_subscription_cleanup.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_detail_app_bar.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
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
  bool _homeScheduleExpanded = true;
  bool _memoryShowMap = false;
  ControllerOfflineCalendar? _calendar;
  final _expandedHomeLedgers = <OfflineRecordKind>{};
  final _homeLedgerKeys = {
    OfflineRecordKind.accounting: GlobalKey(),
    OfflineRecordKind.points: GlobalKey(),
  };
  final _homePreviews =
      <
        (OfflineRecordKind, String, String?, DateTime, int?),
        Future<List<Map<String, dynamic>>>
      >{};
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
  bool _openingEntry = false;
  bool _openingMemory = false;
  bool _openingLinkedLedger = false;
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
    if (kind == OfflineRecordKind.memories) _showMemory(refresh: true);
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

  void _reloadFirstPage({String? deletedAccountId}) {
    if (_kind == OfflineRecordKind.memories) {
      _memory.reload();
      return;
    }
    setState(() {
      _filters.applyKeyword(_ledgerSearch.text);
      _loadLedger(deletedAccountId: deletedAccountId);
    });
  }

  void _showMemory({bool refresh = false}) {
    final loc = AppLocalizations.of(context)!;
    _memory.show((
      free: loc.free,
      pay: loc.pay,
      indoor: loc.indoor,
      outdoor: loc.outdoor,
    ), refresh: refresh);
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
        if (mounted && _kind == OfflineRecordKind.memories) _showMemory();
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
    _homePreviews.clear();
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
        _homePreviews.clear();
        return const SizedBox.shrink();
      }
      return DashboardBody(
        scrollKey: PageStorageKey(('offline-home', widget.profile.account)),
        onRefresh: _home.refreshAll,
        sections: [
          if (data != null)
            TodayLifeOverviewCard(
              accountingQuickAddEnabled: !_home.quickEntry.switchingLedger(
                points: false,
              ),
              pointsQuickAddEnabled: !_home.quickEntry.switchingLedger(
                points: true,
              ),
              showPoints: _pointsAllowed,
              offlineSummary: data,
              offlineScheduleReady:
                  _home.revisionOf(OfflineHomeSection.schedule) != null,
              offlineAccountingReady:
                  _home.revisionOf(OfflineHomeSection.accounting) != null,
              offlinePointsReady:
                  _home.revisionOf(OfflineHomeSection.points) != null,
              onSchedulePressed: _showHomeSchedule,
              onAccountingPressed: () =>
                  _showHomeLedger(OfflineRecordKind.accounting),
              onPointsPressed: () => _showHomeLedger(OfflineRecordKind.points),
              onAccountingQuickAdd: () =>
                  _quickAdd(OfflineRecordKind.accounting, data.accounting),
              onPointsQuickAdd: _pointsAllowed
                  ? () => _quickAdd(OfflineRecordKind.points, data.points)
                  : null,
            ),
          _homeSection(
            OfflineHomeSection.schedule,
            data == null
                ? null
                : () => TodayScheduleCard(
                    showPoints: _pointsAllowed,
                    key: _homeScheduleKey,
                    isExpanded: _homeScheduleExpanded,
                    onExpansionChanged: (value) {
                      setState(() => _homeScheduleExpanded = value);
                    },
                    offlineEvents: data.events,
                    offlineAccountingAvailable: data.accounting != null,
                    offlinePointsAvailable: data.points != null,
                    offlineMemoryAvailable: widget.profile.allowsResource(
                      OfflineRecordKind.memories.resource,
                    ),
                    onOfflineComplete: (event) =>
                        _completeHomeEvent(event, data),
                    onOpenOfflineCalendar: () =>
                        _openPage(PageType.personalEvent),
                  ),
          ),
          _homeSection(
            OfflineHomeSection.accounting,
            data == null
                ? null
                : () => _homeLedger(OfflineRecordKind.accounting, data),
          ),
          if (_pointsAllowed)
            _homeSection(
              OfflineHomeSection.points,
              data == null
                  ? null
                  : () => _homeLedger(OfflineRecordKind.points, data),
            ),
        ],
      );
    },
  );

  Widget _homeSection(OfflineHomeSection section, Widget Function()? card) {
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (card != null && _home.revisionOf(section) != null) card(),
        if (_home.loading(section)) const LinearProgressIndicator(),
        if (_home.failed(section))
          DashboardLoadFailure(
            sectionLabel: switch (section) {
              OfflineHomeSection.schedule => loc.todaySchedule,
              OfflineHomeSection.accounting => loc.accountRecords,
              OfflineHomeSection.points => loc.pointsRecord,
            },
            onRetry: () => _home.refresh(section),
          ),
      ],
    );
  }

  void _showHomeLedger(OfflineRecordKind kind) {
    setState(() => _expandedHomeLedgers.add(kind));
    revealDashboardSection(
      _homeLedgerKeys[kind]!,
      isCurrent: _hasCurrentHomeView,
    );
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

  Widget _homeLedger(OfflineRecordKind kind, OfflineHomeSummary home) {
    final points = kind == OfflineRecordKind.points;
    final account = points ? home.points : home.accounting;
    final id = parseOptionalStringValue(account?['id']);
    final loc = AppLocalizations.of(context)!;
    final expanded = _expandedHomeLedgers.contains(kind);
    final today = DateUtils.dateOnly(DateTime.now());
    final currency = points ? null : home.currency;
    Future<List<Map<String, dynamic>>> readPreview() =>
        _controller.readHomeLedgerPreview(kind, id!, today, currency: currency);
    final previewKey = (kind, id ?? '', currency, today);
    final readKey = (
      kind,
      id ?? '',
      currency,
      today,
      _home.revisionOf(_homeLedgerSection(kind)),
    );
    _homePreviews.removeWhere((key, _) => key.$1 == kind && key != readKey);
    final future = expanded && id != null
        ? _homePreviews.putIfAbsent(readKey, readPreview)
        : null;
    final selector = DashboardAccountSelector(
      captureScope: () => _ledgerRouteScope(() => _atHome),
      icon: points ? Icons.stars : Icons.account_balance_wallet,
      selectedAccountId: id,
      selectedAccountName: _homeAccountName(account),
      accountPageLabel: points ? loc.pointsRecord : loc.accountRecords,
      onOpenAccountPage: () => _section(kind),
      loadAccounts: _deviceAccountLoader(kind, selected: account),
      onChanged: (option) => _home.changeLedgerSelection(
        _homeLedgerSection(kind),
        () => _controller.selectHomeLedger(kind, option?.id),
      ),
    );
    void expand(bool value) => setState(() {
      if (value) {
        _expandedHomeLedgers.add(kind);
      } else {
        _expandedHomeLedgers.remove(kind);
      }
    });
    void open() =>
        account == null ? _section(kind) : _section(kind.child!, account);
    void quickAdd() => unawaited(_quickAdd(kind, account));
    return KeyedSubtree(
      key: _homeLedgerKeys[kind],
      child: DashboardLedgerPreview<Map<String, dynamic>>(
        key: ValueKey((widget.profile.account, previewKey)),
        future: future,
        builder: (context, preview) {
          final rows = preview.rows;
          final retry = future != null && preview.failed
              ? () async {
                  final operation = readPreview();
                  setState(() => _homePreviews[readKey] = operation);
                  try {
                    await operation;
                  } catch (_) {
                    // The shared preview shows the retry state.
                  }
                }
              : null;
          return points
              ? PointSummaryCard(
                  isExpanded: expanded,
                  onExpansionChanged: expand,
                  offline: _statistics,
                  localAccountId: id,
                  localToday: home.pointsToday,
                  localRecords: rows
                      .map(PointRecordItem.fromJson)
                      .toList(growable: false),
                  localSelector: selector,
                  localOpenAccount: open,
                  localQuickAdd: _home.quickEntry.switchingLedger(points: true)
                      ? null
                      : quickAdd,
                  localLoading: preview.loading,
                  localRetry: retry,
                )
              : IncomeExpenseSummaryCard(
                  isExpanded: expanded,
                  onExpansionChanged: expand,
                  offline: _statistics,
                  localAccountId: id,
                  localCurrency: home.currency,
                  localToday: home.accountingToday,
                  localRecords: rows
                      .map(IncomeExpenseItem.fromJson)
                      .toList(growable: false),
                  localSelector: selector,
                  localOpenAccount: open,
                  localQuickAdd: _home.quickEntry.switchingLedger(points: false)
                      ? null
                      : quickAdd,
                  localLoading: preview.loading,
                  localRetry: retry,
                );
        },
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
    final pointsId = parseOptionalStringValue(home.points?['id']);
    ({(bool, String)? accounting, (bool, String)? points})? defaults;
    try {
      defaults = await _controller.completionLedgerDefaults(
        accountingId: accountingId,
        pointsId: pointsId,
      );
    } catch (_) {
      // If defaults cannot be loaded, the form can still use neutral defaults.
    }
    if (!scope.isCurrent()) return;
    final choice = await showEventCompletionSheet(
      context,
      eventName: event.name,
      accountingAccountName: _homeAccountName(home.accounting),
      accountingCurrency: home.currency,
      pointAccountName: _homeAccountName(home.points),
      allowPoints: _pointsAllowed,
      scope: scope,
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
    if (!scope.isCurrent() || choice == null) return;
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
      );
    } catch (_) {
      if (scope.isCurrent()) {
        showEventCompletionFeedback(
          context,
          const ModelEventCompletionResult.notCompleted(rolledBack: true),
        );
      }
      return;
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
    if (_openingEntry) return;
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
        target = await _controller.readDetail(kind, choice.id);
      }
      if (!isCurrent()) return;
      final id = parseStringValue(target['id']);
      if (id.isEmpty) return;
      await _editLedgerEntry(kind.child!, target, id, null, homeScope: scope);
    } catch (_) {
      if (isCurrent()) {
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.accountListLoadFailed)));
      }
    }
  }

  void _searchLedger(String text) => _filters.debounce(text, _reloadFirstPage);

  Widget _recordExplorer(AppLocalizations loc) {
    final points = !_kind.needsCurrency;
    final currency = points
        ? ''
        : parseOptionalStringValue(_parent?['main_currency']) ??
              currencyList.first;
    return Column(
      children: [
        WidgetsRecordExplorer(
          searchController: _ledgerSearch,
          searchHint: loc.recordSearchHint,
          clearTooltip: loc.clear,
          categories: [
            RecordCategoryFilterOption(
              value: null,
              label: loc.recordAllCategories,
            ),
            for (final key in _entryCategories)
              RecordCategoryFilterOption(
                value: key,
                label: RecordCategories.label(loc, key),
              ),
          ],
          selectedCategory: _filters.category,
          selectedDirection: _filters.positive,
          positiveLabel: points ? loc.eventPointIncrease : loc.eventIncome,
          negativeLabel: points ? loc.eventPointDecrease : loc.eventExpense,
          onDirectionSelected: (value) {
            _filters.positive = value;
            _reloadFirstPage();
          },
          onSearchChanged: _searchLedger,
          onCategorySelected: (value) {
            _filters.category = value;
            _reloadFirstPage();
          },
          metrics: buildLedgerExplorerMetrics(
            context,
            points: points,
            totals: _ledgerPages.page?.totals,
            currency: currency,
          ),
        ),
      ],
    );
  }

  Future<void> _exportDevice({bool memoriesOnly = false}) async {
    final loc = AppLocalizations.of(context)!;
    final result = await _deviceExport.export(
      exporter: context.read<ServiceExportPlatform>(),
      loc: loc,
      memoriesOnly: memoriesOnly,
    );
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
                notice: loc.offlineReconnectHint,
                actions: DeviceDataActions(
                  exportState: _deviceExport,
                  onExport: _exportDevice,
                  cleanup: SubscriptionDataCleanup(
                    dateOnly: true,
                    offlineController: controller,
                    offlineChanges: changes,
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

  Future<bool> _refreshAfterOfflineCleanup(
    Set<PersonalCleanupModule> modules,
  ) async {
    bool current() =>
        mounted && identical(widget.access.active, widget.profile);
    if (!current()) return false;
    final sections = <OfflineHomeSection>{
      if (modules.contains(PersonalCleanupModule.calendar))
        OfflineHomeSection.schedule,
      if (modules.contains(PersonalCleanupModule.accounting))
        OfflineHomeSection.accounting,
      if (modules.contains(PersonalCleanupModule.points))
        OfflineHomeSection.points,
    };
    final calendar = _calendar;
    final calendarRefresh = sections.contains(OfflineHomeSection.schedule)
        ? calendar?.refreshAfterCleanup(
            visible: !_atHome && _kind == OfflineRecordKind.calendar,
          )
        : null;
    Future<void>? ledgerRefresh;
    for (final (section, kind) in [
      (OfflineHomeSection.accounting, OfflineRecordKind.accounting),
      (OfflineHomeSection.points, OfflineRecordKind.points),
    ]) {
      if (!sections.contains(section)) continue;
      _controller.invalidateLedgerModuleStatistics(kind);
      if (!_atHome && (_kind == kind || _kind.parent == kind)) {
        ledgerRefresh = _loadLedger();
      }
    }
    final reloadMemories =
        modules.contains(PersonalCleanupModule.memories) &&
        !_atHome &&
        _kind == OfflineRecordKind.memories;
    await Future.wait<void>([
      for (final section in sections) _home.refresh(section),
      if (reloadMemories) _memory.refresh(),
      ?ledgerRefresh,
    ]);
    final calendarOk = await (calendarRefresh ?? Future.value(true));
    return current() &&
        calendarOk &&
        (ledgerRefresh == null || _ledgerPages.error == null) &&
        !sections.any(_home.failed) &&
        (!reloadMemories || _memory.error == null);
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
      if (parentId != null) await _editLedgerEntry(kind, parent!, parentId, id);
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
      }
      _reloadFirstPage();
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
          : await _controller.readDetail(OfflineRecordKind.memories, id);
      if (!current()) return;
      await openEventEditor(
        detailDialog ?? context,
        builder: (_) => WidgetsRouteScope(
          changes: widget.access,
          isCurrent: current,
          child: PageMemoryAdd.offline(
            offlineOwner: widget.profile.account,
            saveOffline: _controller.saveMemory,
            existingEvent:
                existing ??
                (detail == null ? null : EventItem.fromJson(json: detail)),
          ),
        ),
        isCurrent: current,
        closeSource: detailDialog == null
            ? null
            : () => Navigator.of(detailDialog).pop(),
        onSaved: (_) async => _reloadFirstPage(),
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

  Future<void> _editLedgerEntry(
    OfflineRecordKind kind,
    Map<String, dynamic> parent,
    String accountId,
    String? id, {
    RouteViewScope? homeScope,
  }) async {
    if (_openingEntry) return;
    final fromHome = homeScope != null;
    final scope =
        homeScope ??
        _ledgerRouteScope(() => _kind == kind && identical(_parent, parent));
    if (!scope.isCurrent()) return;
    _openingEntry = true;
    try {
      Map<String, dynamic>? detail;
      try {
        detail = await _controller.ledgerEntryDraft(
          kind,
          accountId: accountId,
          id: id,
        );
      } on ManualEntryDefaultsUnavailable {
        if (!scope.isCurrent()) return;
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
      }
      if (!scope.isCurrent()) return;
      final source = id == null && !fromHome
          ? widget._linkedEntry?.event
          : null;
      final draft = source == null
          ? detail
          : {...?detail, 'description': source.name};
      final now = id == null && !fromHome
          ? _newEntryDate.value
          : DateTime.now();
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
        _reloadFirstPage();
      }
    } catch (_) {
      if (!scope.isCurrent()) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
    } finally {
      _openingEntry = false;
    }
  }

  Future<bool> _delete(String id, {String? accountName}) async {
    final loc = AppLocalizations.of(context)!;
    final kind = _kind;
    final parent = _parent;
    final scope = _ledgerRouteScope(
      () => !_atHome && _kind == kind && identical(_parent, parent),
    );
    if (accountName != null) {
      bool current() => scope.isCurrent();
      final deleted = await runLedgerAccountDeletion(
        context,
        name: accountName,
        isCurrent: current,
        scope: scope,
        remove: () => _controller.delete(kind, id),
      );
      if (deleted && current()) _reloadFirstPage(deletedAccountId: id);
      return deleted;
    }
    final confirmed = await confirmLedgerRecordDeletion(context, scope: scope);
    if (!confirmed || !scope.isCurrent()) return false;
    try {
      await _controller.delete(kind, id);
      if (scope.isCurrent()) {
        _entryChanged = true;
        widget._linkedEntry?.onChanged();
        _reloadFirstPage();
      }
      return true;
    } catch (_) {
      if (scope.isCurrent()) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
      }
      return false;
    }
  }

  Future<bool> _deleteMemory(
    BuildContext source,
    String id,
    String name,
  ) async {
    bool current() =>
        mounted &&
        _kind == OfflineRecordKind.memories &&
        identical(widget.access.active, widget.profile);
    final deleted = await runEventDeletion(
      source,
      name: name,
      isCurrent: current,
      remove: () => _controller.delete(OfflineRecordKind.memories, id),
    );
    if (deleted && current()) _reloadFirstPage();
    return deleted;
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
    bool isCurrent() =>
        mounted &&
        _kind == sourceKind &&
        identical(widget.access.active, widget.profile);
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
        isCurrent: isCurrent,
        loadSource: () async =>
            source ??
            EventItem.fromJson(
              json: await _controller.readDetail(sourceKind, eventId),
            ),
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
        await _memory.reload();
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

  DashboardAccountLoader _deviceAccountLoader(
    OfflineRecordKind kind, {
    Map<String, dynamic>? selected,
  }) => ({required search, cursor, selectedId}) async {
    final id = parseOptionalStringValue(selected?['id']);
    final offset = parseIntValue(cursor?['offset']);
    final rows = await _controller.readLedgerRows(
      kind,
      offset: offset,
      ledgerSearch: search,
    );
    final options = [
      if (offset == 0 &&
          search.isEmpty &&
          id == selectedId &&
          selected != null &&
          !rows
              .take(ControllerOfflineRecords.pageSize)
              .any((row) => row['id'] == id))
        selected,
      ...rows.take(ControllerOfflineRecords.pageSize),
    ];
    return DashboardAccountOptionPage(
      rows: [
        for (final row in options)
          DashboardAccountOption(
            id: parseStringValue(row['id']),
            name: _homeAccountName(row) ?? '',
            category: parseStringValue(row['category']),
          ),
      ],
      nextCursor: rows.length > ControllerOfflineRecords.pageSize
          ? {'offset': offset + ControllerOfflineRecords.pageSize}
          : null,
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
        profile.allowsResource(ledger.resource) &&
        profile.allowsResource(entryKind.resource);
    if (_openingLinkedLedger || !current()) return;
    _openingLinkedLedger = true;
    final loc = AppLocalizations.of(context)!;
    try {
      final changedAccount = await openLinkedLedgerDetail<Map<String, dynamic>>(
        context: sourceDialog ?? context,
        isCurrent: current,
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
            currency: draft.currency,
          ),
          idOf: (row) => parseStringValue(row['id']),
          nameOf: (row) => _homeAccountName(row) ?? '',
          lease: access,
          isCurrent: current,
        ),
        confirmAccess: () => access.confirmActive(profile),
        buildDetail: (_, account, markChanged) => WidgetsRouteScope(
          changes: access,
          isCurrent: current,
          child: PageOfflineWorkspace._linked(
            access: access,
            profile: profile,
            entry: (
              kind: entryKind,
              account: account,
              event: ModelLinkedEntryDraft(id: eventId, name: eventName),
              onChanged: markChanged,
            ),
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
    } finally {
      _openingLinkedLedger = false;
    }
  }

  Future<void> _openMemory(String id) {
    final access = widget.access;
    final profile = widget.profile;
    return showDialog<void>(
      context: context,
      builder: (dialog) {
        final loc = AppLocalizations.of(dialog)!;
        return WidgetsRouteScope(
          changes: access,
          isCurrent: () =>
              mounted &&
              identical(access.active, profile) &&
              profile.validAt(DateTime.now()) &&
              profile.allowsResource(OfflineRecordKind.memories.resource),
          child: WidgetsMemoryDetailLoader<Map<String, dynamic>>(
            read: () => _controller.readDetail(OfflineRecordKind.memories, id),
            builder: (detail) {
              final id = parseStringValue(detail['id']);
              final event = EventItem.fromJson(json: detail);
              final editable =
                  identical(widget.access.active, widget.profile) &&
                  widget.profile.allowsResource(
                    OfflineRecordKind.memories.resource,
                  );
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
                  () => _copyLocalEvent(
                    OfflineRecordKind.memories,
                    id,
                    source: event,
                  ),
                ),
                onEdit: editable
                    ? () => unawaited(
                        _editMemory(id, existing: event, detailDialog: dialog),
                      )
                    : null,
                onDelete: editable
                    ? () async {
                        if (await _deleteMemory(dialog, id, event.name) &&
                            dialog.mounted) {
                          Navigator.pop(dialog);
                        }
                      }
                    : null,
              );
            },
          ),
        );
      },
    );
  }

  Widget _ledgerEntryTile(Map<String, dynamic> row, NumberFormat formatter) {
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
      formatter: formatter,
      currency: parseOptionalStringValue(row['currency']),
      onEdit: () => _edit(row),
      onDelete: () => _delete(id),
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
              context: context,
              loc: loc,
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
              empty: _memory.events.isEmpty && !_memory.hasMore,
              showMap: _memoryShowMap,
              onClear: _memory.hasFilters ? _memory.clear : null,
              list: WidgetsMemoryTimelineList(
                key: const PageStorageKey('offline-memory-timeline'),
                events: _memory.events,
                footer: WidgetsLoadMore(
                  owner: _memory,
                  hasMore: _memory.hasMore,
                  enabled: !_memory.loading && _memory.error == null,
                  loading: _memory.loadingMore,
                  error: _memory.loadMoreError,
                  scope: (
                    filter.keywords,
                    filter.startDate,
                    filter.endDate,
                    _memory.selectedCity,
                    _memory.refreshRevision,
                  ),
                  count: _memory.events.length,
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
            scope: _ledgerRouteScope(() => !_atHome && _kind == kind),
            isCurrent: () =>
                mounted &&
                !_atHome &&
                _kind == kind &&
                identical(widget.access.active, widget.profile),
            save: (currency) async {
              final changed = await _controller.switchAccountingCurrency(
                id,
                currency,
              );
              if (changed &&
                  mounted &&
                  !_atHome &&
                  _kind == kind &&
                  identical(widget.access.active, widget.profile)) {
                _ledgerPages.patchVisibleRows(
                  (row) => row['id'] == id
                      ? {...row, 'main_currency': currency}
                      : row,
                );
              }
              return changed;
            },
            refresh: () => _refreshLedgerCurrencySummary(id),
          ),
        LedgerAccountEditButton(onPressed: () => _edit(row)),
        IconButton(
          tooltip: loc.delete,
          icon: const Icon(Icons.delete),
          color: Colors.redAccent,
          onPressed: () => _delete(id, accountName: name),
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
    bool current() =>
        mounted &&
        _kind == kind &&
        identical(widget.access.active, widget.profile);
    final picked = await pickLedgerAccountImage();
    if (picked == null || !current()) return;
    final bytes = await picked.readAsBytes();
    if (!current()) return;
    await _controller.saveLedgerImage(kind, id, bytes);
    if (current()) {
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
                          onClear: _reloadFirstPage,
                        ),
                        loading: waiting,
                        failed: failed,
                        onRetry: _reloadFirstPage,
                        viewportKey: viewportKey,
                        itemCount: rows.length,
                        footer: footer,
                        onLoadMore: _ledgerPages.loadMore,
                        itemBuilder: (_, index) =>
                            _ledgerAccountCard(loc, rows[index]),
                      );
                    }
                    final ledgerFormatter = NumberFormat(
                      _kind.needsCurrency ? '#,##0.####' : '#,##0',
                      loc.localeName,
                    );
                    final header = <Widget>[
                      if (_kind.isEntry && _parent != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ledgerTotals(_kind.parent!, _parent!),
                        ),
                      if (_kind.isEntry) ...[
                        WidgetsRecordDateTimePicker(
                          value: _newEntryDate.value,
                          onChanged: (value) =>
                              setState(() => _newEntryDate.select(value)),
                        ),
                        WidgetsLedgerManualEntryButton(
                          onPressed: () => _edit(),
                        ),
                        _recordExplorer(loc),
                      ],
                      if (waiting || failed || rows.isEmpty)
                        WidgetsLedgerResultStatus(
                          loading: waiting,
                          failed: failed,
                          empty: rows.isEmpty,
                          retryLabel: loc.retry,
                          emptyLabel: loc.noData,
                          onRetry: _reloadFirstPage,
                        ),
                    ];
                    return WidgetsLedgerListViewport(
                      key: viewportKey,
                      slivers: [
                        SliverToBoxAdapter(child: Column(children: header)),
                        buildLedgerRecordSliver(
                          recordCount: rows.length,
                          recordBuilder: (_, index) =>
                              _ledgerEntryTile(rows[index], ledgerFormatter),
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
