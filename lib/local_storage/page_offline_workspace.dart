import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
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
import 'package:life_pilot/game/page_game_my_questions.dart';
import 'package:life_pilot/game/social/page_game_social_questions.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/widgets_offline_game_lease.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/controller_offline_memory.dart';
import 'package:life_pilot/local_storage/model_offline_ledger_entry.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/widgets_memory_dialog.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/widgets_memory_filters.dart';
import 'package:life_pilot/event/widgets_event_map.dart' show WidgetsEventMap;
import 'package:life_pilot/utils/widgets/widgets_appbar.dart'
    show buildEventToolbarActions;
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_body.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/event_completion_sheet.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/income_expense_summary_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/point_summary_card.dart';
import 'package:life_pilot/pages/home/model/event/calendar_event.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_life_overview_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/today_schedule_card.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_detail_app_bar.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/service/export/service_export_platform.dart';
import 'package:life_pilot/utils/service/service_personal_data.dart';
import 'package:provider/provider.dart';

class PageOfflineWorkspace extends StatefulWidget {
  const PageOfflineWorkspace({
    required this.access,
    required this.profile,
    super.key,
  });
  final ControllerOfflineAccess access;
  final OfflineProfile profile;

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
  final _expandedHomeLedgers = <OfflineRecordKind>{};
  final _homeLedgerKeys = {
    OfflineRecordKind.accounting: GlobalKey(),
    OfflineRecordKind.points: GlobalKey(),
  };
  final _homePreviews =
      <(OfflineRecordKind, String), Future<List<Map<String, dynamic>>>>{};
  final _homeScheduleKey = GlobalKey();
  final _ledgerSearch = TextEditingController();
  String _appliedLedgerSearch = '';
  Timer? _searchDelay;
  bool? _positiveEntry;
  String? _entryCategory;
  DateTime? _newEntryDate;
  Future<({num positive, num negative})>? _entryTotals;
  late Future<OfflineHomeSummary> _home = _controller.readHome(DateTime.now());
  Map<String, dynamic>? _parent;
  EventItem? _linkedEvent;
  OfflineRecordKind? _entryOrigin;
  bool _entryReturnHome = false;
  bool _entryChanged = false;
  ({
    OfflineRecordKind kind,
    Future<List<Map<String, dynamic>>> firstPage,
    List<Map<String, dynamic>> extraRows,
    bool? hasMore,
    String search,
  })?
  _returnOverview;
  late Future<List<Map<String, dynamic>>> _rows = _read();
  final _extraRows = <Map<String, dynamic>>[];
  bool? _moreRows;
  Future<void>? _appendRead;
  bool _openingEntry = false;
  bool _openingMemory = false;
  bool _exportingDevice = false;

  Future<List<Map<String, dynamic>>> _read({
    bool refreshTotals = true,
    int offset = 0,
  }) {
    final parentId = _parent?['id'] as String?;
    final keyword = _appliedLedgerSearch;
    final loc = AppLocalizations.of(context)!;
    final categorySearchKeys = <String>{
      if (_kind.isEntry && keyword.isNotEmpty)
        for (final key in _entryCategories)
          if (RecordCategories.label(loc, key).toLowerCase().contains(keyword))
            key,
    };
    if (refreshTotals && _kind.isEntry && parentId != null) {
      final page = _controller.readLedgerFirstPage(
        _kind,
        parentId: parentId,
        ledgerSearch: keyword,
        positiveEntry: _positiveEntry,
        primaryCategory: _entryCategory,
        categorySearchKeys: categorySearchKeys,
        currency: _kind.needsCurrency
            ? parseOptionalStringValue(_parent?['main_currency']) ??
                  currencyList.first
            : null,
      );
      _entryTotals = page.then(
        (result) => (positive: result.positive, negative: result.negative),
      );
      _entryTotals!.ignore();
      return page.then((result) => result.rows);
    } else if (!_kind.isEntry) {
      _entryTotals = null;
    }
    return _controller.read(
      _kind,
      parentId: parentId,
      offset: offset,
      accountCategory: _kind.isLedger ? _ledgerCategory(_kind) : null,
      ledgerSearch: keyword,
      positiveEntry: _positiveEntry,
      primaryCategory: _entryCategory,
      categorySearchKeys: categorySearchKeys,
    );
  }

  Iterable<String> get _entryCategories => _kind.needsCurrency
      ? RecordCategories.accounting
      : RecordCategories.points;

  void _section(
    OfflineRecordKind kind, [
    Map<String, dynamic>? parent,
    EventItem? linkedEvent,
  ]) {
    if (!widget.profile.allowsResource(kind.resource)) return;
    final previous =
        !_atHome && _kind.isLedger && kind.isEntry && linkedEvent == null
        ? (
            kind: _kind,
            firstPage: _rows,
            extraRows: [..._extraRows],
            hasMore: _moreRows,
            search: _appliedLedgerSearch,
          )
        : null;
    _searchDelay?.cancel();
    _ledgerSearch.clear();
    setState(() {
      _entryOrigin = linkedEvent != null ? _kind : null;
      _returnOverview = previous;
      _entryChanged = false;
      _entryReturnHome = kind.isEntry && _atHome;
      _atHome = false;
      _memoryShowMap = false;
      _appliedLedgerSearch = '';
      _positiveEntry = null;
      _entryCategory = null;
      _newEntryDate = null;
      _kind = kind;
      _parent = parent;
      _linkedEvent = linkedEvent;
      _resetAppend();
      if (kind != OfflineRecordKind.calendar &&
          kind != OfflineRecordKind.memories) {
        _rows = _read();
      }
    });
    if (kind == OfflineRecordKind.memories) _showMemory(refresh: true);
  }

  void _backFromEntry() {
    final previous = _returnOverview;
    if (_entryReturnHome) {
      _openPage(PageType.home);
    } else if (previous != null && !_entryChanged) {
      _searchDelay?.cancel();
      setState(() {
        _kind = previous.kind;
        _parent = null;
        _linkedEvent = null;
        _entryTotals = null;
        _returnOverview = null;
        _resetAppend();
        _ledgerSearch.text = previous.search;
        _appliedLedgerSearch = previous.search;
        _rows = previous.firstPage.then((value) => value);
        _extraRows.addAll(previous.extraRows);
        _moreRows = previous.hasMore;
      });
    } else {
      _section(_entryOrigin ?? _kind.parent!);
    }
  }

  void _reloadFirstPage() {
    if (_kind == OfflineRecordKind.memories) {
      _memory.reload();
      return;
    }
    setState(() {
      _appliedLedgerSearch = _ledgerSearch.text.trim().toLowerCase();
      _resetAppend();
      _rows = _read();
    });
  }

  void _resetAppend() {
    _extraRows.clear();
    _moreRows = null;
    _appendRead = null;
  }

  Future<void> _appendRows(int count) {
    if (_appendRead != null) return _appendRead!;
    final generation = _rows;
    final operation = () async {
      final rows = await _read(refreshTotals: false, offset: count);
      if (!mounted || !identical(_rows, generation)) return;
      setState(() {
        _extraRows.addAll(rows.take(ControllerOfflineRecords.pageSize));
        _moreRows = rows.length > ControllerOfflineRecords.pageSize;
      });
    }();
    return _appendRead = operation.whenComplete(() {
      if (identical(_rows, generation)) _appendRead = null;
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
    _searchDelay?.cancel();
    _ledgerSearch.dispose();
    _memory.dispose();
    super.dispose();
  }

  void _openPage(PageType page) {
    if (!_allowsPage(page)) return;
    if (page == PageType.game) {
      unawaited(_openGames());
    } else if (page == PageType.home) {
      _searchDelay?.cancel();
      setState(() {
        _atHome = true;
        _homePreviews.clear();
        _home = _controller.readHome(DateTime.now());
      });
    } else if (_pages[page] case final kind?) {
      _section(kind);
    }
  }

  Widget _buildHome() => FutureBuilder<OfflineHomeSummary>(
    future: _home,
    builder: (context, snapshot) {
      final data = snapshot.data;
      return DashboardBody(
        loading: data == null,
        failed: snapshot.hasError,
        onRefresh: () async {
          _openPage(PageType.home);
          try {
            await _home;
          } catch (_) {
            // The FutureBuilder presents the error and retry.
          }
        },
        sections: data == null
            ? const []
            : [
                TodayLifeOverviewCard(
                  showPoints: _pointsAllowed,
                  offlineSummary: data,
                  onSchedulePressed: _showHomeSchedule,
                  onAccountingPressed: () =>
                      _showHomeLedger(OfflineRecordKind.accounting),
                  onPointsPressed: () =>
                      _showHomeLedger(OfflineRecordKind.points),
                  onAccountingQuickAdd: data.accounting == null
                      ? null
                      : () => _quickAdd(
                          OfflineRecordKind.accounting,
                          data.accounting!,
                        ),
                  onPointsQuickAdd: data.points == null
                      ? null
                      : () => _quickAdd(OfflineRecordKind.points, data.points!),
                ),
                TodayScheduleCard(
                  showPoints: _pointsAllowed,
                  key: _homeScheduleKey,
                  isExpanded: _homeScheduleExpanded,
                  onExpansionChanged: (value) {
                    setState(() => _homeScheduleExpanded = value);
                  },
                  offlineEvents: data.events,
                  onOfflineComplete: (event) => _completeHomeEvent(event, data),
                  onOpenOfflineCalendar: () =>
                      _openPage(PageType.personalEvent),
                ),
                _homeLedger(OfflineRecordKind.accounting, data),
                if (_pointsAllowed) _homeLedger(OfflineRecordKind.points, data),
              ],
      );
    },
  );

  void _showHomeLedger(OfflineRecordKind kind) {
    setState(() => _expandedHomeLedgers.add(kind));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _homeLedgerKeys[kind]!.currentContext;
      if (!mounted || target == null) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _reloadHomeLedger(OfflineRecordKind kind) {
    final current = _home;
    final now = DateTime.now();
    setState(() {
      _home = () async {
        final before = await current;
        try {
          final after = await _controller.refreshHomeLedger(before, kind, now);
          if (mounted) _homePreviews.removeWhere((key, _) => key.$1 == kind);
          return after;
        } catch (_) {
          if (mounted && _atHome) {
            final loc = AppLocalizations.of(context)!;
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
          }
          return before;
        }
      }();
    });
  }

  Widget _homeLedger(OfflineRecordKind kind, OfflineHomeSummary home) {
    final points = kind == OfflineRecordKind.points;
    final account = points ? home.points : home.accounting;
    final id = parseOptionalStringValue(account?['id']);
    final loc = AppLocalizations.of(context)!;
    final expanded = _expandedHomeLedgers.contains(kind);
    Future<List<Map<String, dynamic>>> readPreview() =>
        _controller.readHomeLedgerPreview(
          kind,
          id!,
          DateTime.now(),
          currency: points ? null : home.currency,
        );
    final previewKey = (kind, id ?? '');
    final future = expanded && id != null
        ? _homePreviews.putIfAbsent(previewKey, readPreview)
        : null;
    final selector = DashboardAccountSelector(
      icon: points ? Icons.stars : Icons.account_balance_wallet,
      selectedAccountId: id,
      selectedAccountName: _homeAccountName(account),
      accountPageLabel: points ? loc.pointsRecord : loc.accountRecords,
      onOpenAccountPage: () => _section(kind),
      loadAccounts: _deviceAccountLoader(kind, selected: account),
      onChanged: (option) async {
        await _controller.selectHomeLedger(kind, option?.id);
        if (mounted && _atHome) _reloadHomeLedger(kind);
      },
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
    final quickAdd = account == null ? null : () => _quickAdd(kind, account);
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: _homeLedgerKeys[kind],
      future: future,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState == ConnectionState.waiting;
        final rows = !waiting && future != null
            ? snapshot.data ?? const []
            : const <Map<String, dynamic>>[];
        final retry = future != null && !waiting && snapshot.hasError
            ? () async {
                final operation = readPreview();
                setState(() => _homePreviews[previewKey] = operation);
                try {
                  await operation;
                } catch (_) {
                  // FutureBuilder shows the retry state.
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
                localQuickAdd: quickAdd,
                localLoading: waiting,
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
                localQuickAdd: quickAdd,
                localLoading: waiting,
                localRetry: retry,
              );
      },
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _homeScheduleKey.currentContext;
      if (!mounted || target == null) return;
      unawaited(
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  Future<void> _completeHomeEvent(
    CalendarEvent event,
    OfflineHomeSummary home,
  ) async {
    final loc = AppLocalizations.of(context)!;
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
    if (!mounted ||
        !_atHome ||
        !identical(widget.access.active, widget.profile)) {
      return;
    }
    final choice = await showEventCompletionSheet(
      context,
      eventName: event.name,
      accountingAccountName: _homeAccountName(home.accounting),
      accountingCurrency: home.currency,
      pointAccountName: _homeAccountName(home.points),
      allowPoints: _pointsAllowed,
      initialAccountingIsIncome: defaults?.accounting?.$1 ?? false,
      initialAccountingCategory:
          defaults?.accounting?.$2 ?? RecordCategories.uncategorized,
      initialPointsArePositive: defaults?.points?.$1 ?? true,
      initialPointCategory:
          defaults?.points?.$2 ?? RecordCategories.uncategorized,
    );
    if (!mounted || !_atHome || choice == null) return;
    try {
      await _controller.completeWithRecords(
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
      if (mounted && _atHome) _openPage(PageType.home);
      try {
        await notifications?.initialize();
        await notifications?.cancelAllEventReminders(eventId: event.id);
      } catch (_) {
        // The record transaction has already committed.
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
      }
    }
  }

  Future<void> _quickAdd(
    OfflineRecordKind kind,
    Map<String, dynamic> account,
  ) async {
    final id = parseStringValue(account['id']);
    if (id.isEmpty) return;
    await _editLedgerEntry(kind.child!, account, id, null, fromHome: true);
  }

  void _searchLedger(String _) {
    _searchDelay?.cancel();
    _searchDelay = Timer(
      const Duration(milliseconds: 250),
      () => _reloadFirstPage(),
    );
  }

  Widget _recordExplorer(AppLocalizations loc) {
    final points = !_kind.needsCurrency;
    final currency = points
        ? ''
        : parseOptionalStringValue(_parent?['main_currency']) ??
              currencyList.first;
    final formatter = NumberFormat(
      points ? '#,##0' : '#,##0.####',
      loc.localeName,
    );
    String metric(num value) => points
        ? formatter.format(value)
        : '${formatter.format(value)} $currency';
    return FutureBuilder<({num positive, num negative})>(
      future: _entryTotals,
      builder: (context, snapshot) {
        final totals = snapshot.connectionState == ConnectionState.done
            ? snapshot.data
            : null;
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
              selectedCategory: _entryCategory,
              onSearchChanged: _searchLedger,
              onCategorySelected: (value) {
                _entryCategory = value;
                _searchDelay?.cancel();
                _reloadFirstPage();
              },
              metrics: [
                if (totals != null) ...[
                  RecordExplorerMetric(
                    icon: Icons.south_west,
                    label: points ? loc.eventPointIncrease : loc.eventIncome,
                    value: metric(totals.positive),
                    color: Colors.green,
                  ),
                  RecordExplorerMetric(
                    icon: Icons.north_east,
                    label: points ? loc.eventPointDecrease : loc.eventExpense,
                    value: metric(totals.negative.abs()),
                    color: Colors.red,
                  ),
                  RecordExplorerMetric(
                    icon: Icons.balance,
                    label: loc.recordNetChange,
                    value: metric(totals.positive + totals.negative),
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ],
            ),
            if (snapshot.hasError)
              TextButton(
                onPressed: () => _reloadFirstPage(),
                child: Text(loc.retry),
              ),
          ],
        );
      },
    );
  }

  Future<void> _exportDevice({bool memoriesOnly = false}) async {
    if (_exportingDevice) return;
    final loc = AppLocalizations.of(context)!;
    final exporter = context.read<ServiceExportPlatform>();
    _exportingDevice = true;
    try {
      final rows = memoriesOnly
          ? await _controller.readMemoryExport()
          : await _controller.readDeviceExport();
      if (memoriesOnly && rows.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(loc.noEventsToExport)));
        }
        return;
      }
      await ServicePersonalData().exportDevice(
        email: widget.profile.account,
        rows: rows,
        confirmAccess: () => widget.access.confirmActive(widget.profile),
        exporter: exporter,
        loc: loc,
        memoriesOnly: memoriesOnly,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.exportSuccess)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.exportFailed)));
      }
    } finally {
      _exportingDevice = false;
    }
  }

  Future<void> _openGames() async {
    if (!_gamesAllowed) return;
    final service = ServiceOfflineGame(widget.access, widget.profile);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (gameContext) => WidgetsOfflineGameLease(
            service: service,
            child: PageGameList.offline(
              offline: service,
              onOfflineManage: () =>
                  _openOfflineQuestions(gameContext, service),
            ),
          ),
        ),
      );
    } finally {
      service.clearQuestionBanks();
    }
  }

  Future<void> _openOfflineQuestions(
    BuildContext context,
    ServiceOfflineGame service,
  ) async {
    if (!service.isUnlocked) return;
    final loc = AppLocalizations.of(context)!;
    final questionGame = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(loc.myQuestions),
        children: [
          for (final (game, label) in [
            ('English RPG Adventure', _label(loc, OfflineRecordKind.grammar)),
            (
              'Word and Sentence Builder',
              _label(loc, OfflineRecordKind.sentence),
            ),
            ('Translation (CH-EN)', 'Translation (CH-EN)'),
            ('Translation (CH-JP)', 'Translation (CH-JP)'),
            ('Translation (CH-KR)', 'Translation (CH-KR)'),
            ('Word Searching', 'Word Searching'),
            ('Social', _label(loc, OfflineRecordKind.social)),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, game),
              child: Text(label),
            ),
        ],
      ),
    );
    if (questionGame == null || !context.mounted || !service.isUnlocked) return;
    final questionService = ServiceGame.offlineQuestions(
      widget.access,
      widget.profile,
    );
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WidgetsOfflineGameLease(
          service: service,
          child: questionGame == 'Social'
              ? PageGameSocialQuestions(service: questionService)
              : PageGameMyQuestions(
                  gameName: questionGame,
                  initialLevel: 1,
                  service: questionService,
                ),
        ),
      ),
    );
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
    Widget editor(Map<String, dynamic>? detail) => WidgetsLedgerAccountForm(
      initialName: parseStringValue(detail?['account']),
      category: detail == null
          ? _ledgerCategory(kind)
          : ModelLedgerAccountCategory.normalize(detail['category']),
      currency: parseOptionalStringValue(detail?['main_currency']),
      isPoints: kind == OfflineRecordKind.points,
      editCategory: true,
      editCurrency: kind.needsCurrency,
      editing: id != null,
      onSave: (draft) => _controller.save(kind, {
        'account': draft.name,
        'category': draft.category.name,
        if (kind.needsCurrency) 'main_currency': draft.currency,
      }, id: id),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => id == null
          ? editor(null)
          : _OfflineDetailDialog(
              read: () => _controller.readDetail(kind, id, parentId: parentId),
              editor: editor,
            ),
    );
    if (saved == true && mounted) _reloadFirstPage();
  }

  void _chooseLedgerCategory(int index) {
    final category = ModelLedgerAccountCategory.visible[index];
    if (!_kind.isLedger || _ledgerCategory(_kind) == category) return;
    setState(() {
      _ledgerCategories[_kind] = category;
      _resetAppend();
      _rows = _read();
    });
  }

  Future<void> _editMemory(String? id) async {
    if (_openingMemory) return;
    _openingMemory = true;
    try {
      final detail = id == null
          ? null
          : await _controller.readDetail(OfflineRecordKind.memories, id);
      if (!mounted || _kind != OfflineRecordKind.memories) return;
      final saved = await Navigator.of(context).push<EventItem>(
        MaterialPageRoute(
          builder: (_) => PageMemoryAdd.offline(
            offlineOwner: widget.profile.account,
            saveOffline: _controller.saveMemory,
            existingEvent: detail == null
                ? null
                : EventItem.fromJson(json: detail),
          ),
        ),
      );
      if (saved != null && mounted && _kind == OfflineRecordKind.memories) {
        _reloadFirstPage();
      }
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
    bool fromHome = false,
  }) async {
    if (_openingEntry) return;
    _openingEntry = true;
    try {
      final detail = await _controller.ledgerEntryDraft(
        kind,
        accountId: accountId,
        id: id,
      );
      if (!mounted ||
          (fromHome
              ? !_atHome
              : _kind != kind || !identical(_parent, parent))) {
        return;
      }
      final source = id == null && !fromHome ? _linkedEvent : null;
      final draft = source == null
          ? detail
          : {...?detail, 'description': source.name};
      final now = id == null && !fromHome
          ? _newEntryDate ?? DateTime.now()
          : DateTime.now();
      Future<void> save(Map<String, Object?> fields) => _controller.save(
        kind,
        {...fields, if (source != null) 'event_id': source.id},
        id: id,
        parentId: accountId,
      );
      final currency = parseOptionalStringValue(parent['main_currency']);
      final saved = switch (kind) {
        OfflineRecordKind.accountingEntry => await showAccountingRecordDialog(
          context,
          ModelOfflineLedgerEntry.accounting(
            draft,
            now: now,
            defaultCurrency: currency,
          ),
          defaultCurrency: currency,
          isNew: id == null,
          onSave: (value) =>
              save(ModelOfflineLedgerEntry.accountingFields(value)),
        ),
        OfflineRecordKind.pointsEntry => await showPointRecordDialog(
          context,
          ModelOfflineLedgerEntry.points(draft, now: now),
          isNew: id == null,
          onSave: (value) => save(ModelOfflineLedgerEntry.pointsFields(value)),
        ),
        _ => null,
      };
      if (saved != null && mounted && fromHome && _atHome) {
        _reloadHomeLedger(kind.parent!);
      } else if (saved != null &&
          mounted &&
          _kind == kind &&
          identical(_parent, parent)) {
        _entryChanged = true;
        _reloadFirstPage();
      }
    } catch (_) {
      if (!mounted) return;
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
    } finally {
      _openingEntry = false;
    }
  }

  Future<void> _delete(String id) async {
    final loc = AppLocalizations.of(context)!;
    final kind = _kind;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(loc.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _controller.delete(kind, id);
      if (mounted && _kind == kind) {
        if (kind.isEntry) _entryChanged = true;
        _reloadFirstPage();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
      }
    }
  }

  String _label(AppLocalizations loc, OfflineRecordKind kind) => switch (kind) {
    OfflineRecordKind.calendar => loc.personalEvent,
    OfflineRecordKind.memories => loc.memoryTrace,
    OfflineRecordKind.accounting ||
    OfflineRecordKind.accountingEntry => loc.accountRecords,
    OfflineRecordKind.points ||
    OfflineRecordKind.pointsEntry => loc.pointsRecord,
    OfflineRecordKind.grammar =>
      '${loc.myQuestions} · ${loc.englishRpgAdventureTitle}',
    OfflineRecordKind.sentence =>
      '${loc.myQuestions} · ${loc.wordSentenceBuilderTitle}',
    OfflineRecordKind.social => '${loc.myQuestions} · ${loc.socialTitle}',
  };

  Widget _rowActions(AppLocalizations loc, Map<String, dynamic> row) =>
      PopupMenuButton<bool>(
        onSelected: (edit) => edit ? _edit(row) : _delete(row['id'] as String),
        itemBuilder: (_) => [
          PopupMenuItem(value: true, child: Text(loc.edit)),
          PopupMenuItem(value: false, child: Text(loc.delete)),
        ],
      );

  Widget _memoryCard(
    AppLocalizations loc,
    Map<String, dynamic> row, {
    VoidCallback? open,
    Widget? trailing,
    EventItem? event,
  }) => WidgetsMemoryCard(
    controllerEvent: null,
    eventViewModel: EventViewModel.buildEventViewModel(
      event: event ?? EventItem.fromJson(json: row),
      parentLocation: '',
      canDelete: true,
      showSubEvents: false,
      loc: loc,
      tableName: TableNames.memoryTrace,
    ),
    tableName: TableNames.memoryTrace,
    offline: true,
    onOpenMap: null,
    onOpenLink: null,
    onTap: open,
    onCopy: () {
      unawaited(
        _copyLocalEvent(OfflineRecordKind.memories, row['id'] as String),
      );
    },
    onAccounting: () {
      unawaited(
        _openLinkedLedger(
          OfflineRecordKind.memories,
          row['id'] as String,
          OfflineRecordKind.accounting,
        ),
      );
    },
    onPoints: _pointsAllowed
        ? () {
            unawaited(
              _openLinkedLedger(
                OfflineRecordKind.memories,
                row['id'] as String,
                OfflineRecordKind.points,
              ),
            );
          }
        : null,
    showSubEvents: false,
    trailing: trailing,
  );

  Future<void> _copyLocalEvent(
    OfflineRecordKind sourceKind,
    String eventId,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final notifications = context.read<ControllerNotification?>();
    final destination = await showEventCopyDestinationSheet(context, const [
      EventCopyDestination.calendar,
      EventCopyDestination.memory,
    ]);
    if (destination == null || !mounted || _kind != sourceKind) {
      return;
    }
    final calendar = ControllerOfflineCalendar(
      _controller,
      notifications: notifications,
    );
    try {
      final source = await _controller.readDetail(sourceKind, eventId);
      if (!mounted || _kind != sourceKind) return;
      final template = buildEventCopyTemplate(
        EventItem.fromJson(json: source),
        currentAccount: widget.profile.account,
      );
      final saved = await Navigator.of(context).push<EventItem>(
        MaterialPageRoute(
          builder: (_) => destination == EventCopyDestination.memory
              ? PageMemoryAdd.offline(
                  offlineOwner: widget.profile.account,
                  saveOffline: _controller.saveMemory,
                  templateEvent: template,
                )
              : PageCalendarAdd.offline(
                  offlineAccount: widget.profile.account,
                  loadOfflineEventsOfDay: (day) =>
                      _controller.readCalendarWindow(day, day),
                  saveOffline: calendar.save,
                  templateEvent: template,
                ),
        ),
      );
      if (saved != null && mounted && _kind == OfflineRecordKind.memories) {
        _memory.reload();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.eventSaveFailed)));
      }
    } finally {
      calendar.dispose();
    }
  }

  DashboardAccountLoader _deviceAccountLoader(
    OfflineRecordKind kind, {
    Map<String, dynamic>? selected,
  }) => ({required search, cursor, selectedId}) async {
    final id = parseOptionalStringValue(selected?['id']);
    final offset = parseIntValue(cursor?['offset']);
    final rows = await _controller.read(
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
    OfflineRecordKind ledger,
  ) async {
    if (!widget.profile.allowsResource(ledger.resource)) return;
    final loc = AppLocalizations.of(context)!;
    try {
      final (detail, linked) = await (
        _controller.readDetail(sourceKind, eventId),
        _controller.linkedLedger(ledger, eventId),
      ).wait;
      if (!mounted || _kind != sourceKind) return;
      var account = linked;
      if (account == null) {
        final option = await showDashboardAccountPicker(
          context,
          loadAccounts: _deviceAccountLoader(ledger),
          lease: widget.access,
          isAvailable: () =>
              identical(widget.access.active, widget.profile) &&
              widget.profile.allowsResource(ledger.resource),
        );
        if (!mounted || _kind != sourceKind || option == null) return;
        account = await _controller.readDetail(ledger, option.id);
      }
      if (!mounted || _kind != sourceKind) return;
      await widget.access.confirmActive(widget.profile);
      if (!mounted || _kind != sourceKind) return;
      _section(ledger.child!, account, EventItem.fromJson(json: detail));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
      }
    }
  }

  Future<void> _openMemory(Map<String, dynamic> row) => showDialog<void>(
    context: context,
    builder: (dialog) {
      final loc = AppLocalizations.of(dialog)!;
      return _OfflineDetailDialog(
        read: () => _controller.readDetail(
          OfflineRecordKind.memories,
          row['id'] as String,
        ),
        editor: (detail) {
          final id = parseStringValue(detail['id']);
          void openLedger(OfflineRecordKind kind) {
            Navigator.pop(dialog);
            unawaited(_openLinkedLedger(OfflineRecordKind.memories, id, kind));
          }

          return WidgetsMemoryDialog(
            controllerEvent: null,
            eventViewModel: EventViewModel.buildEventViewModel(
              event: EventItem.fromJson(json: detail),
              parentLocation: '',
              canDelete: true,
              showSubEvents: true,
              loc: loc,
              tableName: TableNames.memoryTrace,
            ),
            tableName: TableNames.memoryTrace,
            onAccounting: () => openLedger(OfflineRecordKind.accounting),
            onPoints: _pointsAllowed
                ? () => openLedger(OfflineRecordKind.points)
                : null,
            onCopy: () {
              Navigator.pop(dialog);
              unawaited(_copyLocalEvent(OfflineRecordKind.memories, id));
            },
            trailing: IconButton(
              tooltip: loc.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () {
                Navigator.pop(dialog);
                _edit(row);
              },
            ),
          );
        },
      );
    },
  );

  Widget _ledgerEntryTile(Map<String, dynamic> row, NumberFormat formatter) {
    final loc = AppLocalizations.of(context)!;
    final date = tryParseDateTimeValue(row['date'], toLocal: true);
    final id = row['id'] as String;
    return WidgetsLedgerRecordTile(
      key: ValueKey(id),
      description: parseStringValue(row['description']),
      displayTime: date == null
          ? ''
          : DateFormat.yMd(loc.localeName).add_Hm().format(date),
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
          MemoryCityFilters(
            counts: _memory.cityCounts,
            total: _memory.totalMatches,
            selected: _memory.selectedCity,
            onSelected: _showMemoryCity,
          ),
          Expanded(
            child: _memory.loading
                ? const Center(child: CircularProgressIndicator())
                : _memory.events.isEmpty
                ? _memory.error != null
                      ? Center(child: MemoryLoadError(onRetry: _memory.reload))
                      : MemoryEmptyState(
                          text: loc.memoryTraceZero,
                          onClear: _memory.hasFilters ? _memory.clear : null,
                        )
                : _memoryShowMap
                ? WidgetsEventMap(
                    counts: _memory.cityCounts,
                    onCitySelected: _showMemoryCity,
                  )
                : WidgetsMemoryTimelineList(
                    key: PageStorageKey((
                      filter.keywords,
                      filter.startDate,
                      filter.endDate,
                      _memory.selectedCity,
                    )),
                    events: _memory.events,
                    footer: WidgetsLoadMore(
                      owner: _memory,
                      hasMore: _memory.hasMore,
                      loading: _memory.loadingMore,
                      error: _memory.error,
                      scope: (
                        filter.keywords,
                        filter.startDate,
                        filter.endDate,
                        _memory.selectedCity,
                      ),
                      count: _memory.events.length,
                      onLoadMore: _memory.loadMore,
                    ),
                    cardBuilder: (_, event) {
                      final row = _memory.rows[event.id]!;
                      return _memoryCard(
                        loc,
                        row,
                        event: event,
                        open: () => _openMemory(row),
                        trailing: _rowActions(loc, row),
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );

  Widget _ledgerTotals(OfflineRecordKind kind, Map<String, dynamic> row) {
    final points = kind == OfflineRecordKind.points;
    return WidgetsRecordTotals(
      accountId: row['id'] as String,
      accountName: parseStringValue(row['account']),
      kind: points
          ? RecordStatisticsKind.points
          : RecordStatisticsKind.accounting,
      currency: points
          ? null
          : parseOptionalStringValue(row['main_currency']) ??
                currencyList.first,
      revision: _rows,
      offline: _statistics,
    );
  }

  Widget _ledgerAccountCard(AppLocalizations loc, Map<String, dynamic> row) {
    final id = row['id'] as String;
    final kind = _kind;
    final name = parseStringValue(row['account']);
    final imageKey = (kind, id);
    return WidgetsLedgerAccountCard(
      key: ValueKey(id),
      title: name == widget.profile.account ? loc.accountDefault : name,
      onOpen: () => _section(kind.child!, row),
      image: AccountImageTile(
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
          IconButton(
            tooltip: loc.accountSwitchCurrency,
            icon: const Icon(Icons.currency_exchange),
            onPressed: () => _chooseLedgerCurrency(id),
          ),
        IconButton(
          tooltip: loc.edit,
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => _edit(row),
        ),
        IconButton(
          tooltip: loc.delete,
          icon: const Icon(Icons.delete),
          color: Colors.redAccent,
          onPressed: () => _delete(id),
        ),
      ],
    );
  }

  Future<void> _chooseLedgerCurrency(String id) async {
    final loc = AppLocalizations.of(context)!;
    final selected = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(loc.accountSwitchCurrency),
        children: [
          for (final currency in currencyList)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, currency),
              child: Text(currency),
            ),
        ],
      ),
    );
    if (!mounted || selected == null || _kind != OfflineRecordKind.accounting) {
      return;
    }
    try {
      await _controller.save(OfflineRecordKind.accounting, {
        'main_currency': selected,
      }, id: id);
      if (mounted && _kind == OfflineRecordKind.accounting) _reloadFirstPage();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.unknownError)));
      }
    }
  }

  Future<void> _changeLedgerImage(OfflineRecordKind kind, String id) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 75,
      );
      if (picked == null || !mounted || _kind != kind) return;
      await _controller.saveLedgerImage(kind, id, await picked.readAsBytes());
      if (mounted && _kind == kind) {
        setState(
          () => _imageRevisions.update(
            (kind, id),
            (v) => v + 1,
            ifAbsent: () => 1,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.unknownError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AppShell(
      bottomNavigationBar: !_atHome && _kind.isLedger
          ? DefaultTabController(
              key: ValueKey(_kind),
              initialIndex: ModelLedgerAccountCategory.visible.indexOf(
                _ledgerCategory(_kind),
              ),
              length: ModelLedgerAccountCategory.visible.length,
              child: WidgetsLedgerAccountCategoryBar(
                points: _kind == OfflineRecordKind.points,
                onTap: _chooseLedgerCategory,
              ),
            )
          : null,
      appBar: !_atHome && _kind.isEntry
          ? WidgetsLedgerDetailAppBar(
              accountName: parseStringValue(_parent?['account']),
              onBack: _backFromEntry,
              onAdd: () => _edit(),
            )
          : MainPageBar(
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
                offlineExport: _exportDevice,
              ),
            ),
      body: Column(
        children: [
          ListTile(
            title: Text(widget.profile.account),
            subtitle: Text(
              '${loc.offlineWorkspaceHint}\n${loc.offlineReconnectHint}',
            ),
          ),
          if (_atHome)
            Expanded(child: _buildHome())
          else ...[
            if (_kind != OfflineRecordKind.calendar && !_kind.isEntry)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _label(loc, _kind),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...buildEventToolbarActions(
                    loc: loc,
                    onAdd: () => _edit(),
                    onSearch: _kind == OfflineRecordKind.memories
                        ? _memory.toggleSearch
                        : null,
                    showMap: _memoryShowMap,
                    onToggleMap: _kind == OfflineRecordKind.memories
                        ? () => setState(() => _memoryShowMap = !_memoryShowMap)
                        : null,
                    onExport: _kind == OfflineRecordKind.memories
                        ? () => _exportDevice(memoriesOnly: true)
                        : null,
                    exportLabel: '${loc.exportExcel} · ${loc.memoryTrace}',
                  ),
                ],
              ),
            if (_kind.isLedger)
              WidgetsAccountSearchField(
                controller: _ledgerSearch,
                hintText: loc.accountName,
                onChanged: _searchLedger,
                onClear: () {
                  _searchDelay?.cancel();
                  _reloadFirstPage();
                },
              ),
            if (_kind == OfflineRecordKind.calendar)
              Expanded(
                child: PageOfflineCalendar(
                  records: _controller,
                  onCopy: (event) =>
                      _copyLocalEvent(OfflineRecordKind.calendar, event.id),
                  onAccounting: (event) => _openLinkedLedger(
                    OfflineRecordKind.calendar,
                    event.id,
                    OfflineRecordKind.accounting,
                  ),
                  onPoints: _pointsAllowed
                      ? (event) => _openLinkedLedger(
                          OfflineRecordKind.calendar,
                          event.id,
                          OfflineRecordKind.points,
                        )
                      : null,
                ),
              )
            else if (_kind == OfflineRecordKind.memories)
              Expanded(child: _memoryTimeline(loc))
            else
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _rows,
                  builder: (context, snapshot) {
                    final waiting =
                        snapshot.connectionState != ConnectionState.done;
                    final rows = waiting || snapshot.hasError
                        ? const <Map<String, dynamic>>[]
                        : snapshot.data ?? [];
                    final visible = [
                      ...rows.take(ControllerOfflineRecords.pageSize),
                      if (!waiting && !snapshot.hasError) ..._extraRows,
                    ];
                    final footer = WidgetsLoadMore(
                      owner: _controller,
                      scope: _rows,
                      count: visible.length,
                      hasMore:
                          _moreRows ??
                          rows.length > ControllerOfflineRecords.pageSize,
                      onLoadMore: () => _appendRows(visible.length),
                    );
                    final ledgerFormatter = _kind.isEntry
                        ? NumberFormat(
                            _kind.needsCurrency ? '#,##0.####' : '#,##0',
                            loc.localeName,
                          )
                        : null;
                    final children = <Widget>[
                      if (_kind.isEntry && _parent != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ledgerTotals(_kind.parent!, _parent!),
                        ),
                      if (_kind.isEntry) ...[
                        WidgetsRecordDateTimePicker(
                          value: _newEntryDate ?? DateTime.now(),
                          onChanged: (value) =>
                              setState(() => _newEntryDate = value),
                        ),
                        _recordExplorer(loc),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final positive in [true, false])
                              FilterChip(
                                label: Text(
                                  _kind.needsCurrency
                                      ? (positive
                                            ? loc.eventIncome
                                            : loc.eventExpense)
                                      : (positive
                                            ? loc.eventPointIncrease
                                            : loc.eventPointDecrease),
                                ),
                                selected: _positiveEntry == positive,
                                onSelected: (selected) {
                                  _positiveEntry = selected ? positive : null;
                                  _searchDelay?.cancel();
                                  _reloadFirstPage();
                                },
                              ),
                          ],
                        ),
                      ],
                      if (waiting)
                        const Center(child: CircularProgressIndicator())
                      else if (snapshot.hasError)
                        Center(
                          child: TextButton(
                            onPressed: () => _reloadFirstPage(),
                            child: Text(loc.retry),
                          ),
                        )
                      else if (rows.isEmpty)
                        Center(child: Text(loc.noData)),
                      for (final row in visible)
                        if (ledgerFormatter != null)
                          _ledgerEntryTile(row, ledgerFormatter)
                        else
                          _ledgerAccountCard(loc, row),
                      if (!waiting && !snapshot.hasError && visible.isNotEmpty)
                        footer,
                    ];
                    return WidgetsLedgerListViewport.rows(
                      itemCount: children.length,
                      itemBuilder: (_, index) => children[index],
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

class _OfflineDetailDialog extends StatefulWidget {
  const _OfflineDetailDialog({required this.read, required this.editor});
  final Future<Map<String, dynamic>> Function() read;
  final Widget Function(Map<String, dynamic>) editor;

  @override
  State<_OfflineDetailDialog> createState() => _OfflineDetailDialogState();
}

class _OfflineDetailDialogState extends State<_OfflineDetailDialog> {
  late var _detail = widget.read();

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _detail,
    builder: (context, snapshot) {
      final detail = snapshot.data;
      if (snapshot.connectionState == ConnectionState.done && detail != null) {
        return widget.editor(detail);
      }
      final loc = AppLocalizations.of(context)!;
      return AlertDialog(
        title: Text(loc.edit),
        content: snapshot.hasError
            ? Text(loc.dashboardLoadFailed)
            : const SizedBox.square(
                dimension: 32,
                child: Center(child: CircularProgressIndicator()),
              ),
        actions: [
          if (snapshot.hasError)
            TextButton(
              onPressed: () => setState(() => _detail = widget.read()),
              child: Text(loc.retry),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(loc.close),
          ),
        ],
      );
    },
  );
}
