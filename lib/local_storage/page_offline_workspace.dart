import 'dart:async';

import 'package:flutter/material.dart';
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
import 'package:life_pilot/game/widgets_my_game_question_card.dart';
import 'package:life_pilot/game/widgets_offline_game_lease.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/controller_offline_memory.dart';
import 'package:life_pilot/local_storage/model_offline_ledger_entry.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/memory_trace/widgets_memory_card.dart';
import 'package:life_pilot/memory_trace/widgets_memory_list.dart';
import 'package:life_pilot/memory_trace/page_memory_add.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_offline_home_summary.dart';
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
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
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';
import 'package:life_pilot/utils/widgets/widgets_search_panel.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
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
  final _expandedHomeLedgers = <OfflineRecordKind>{};
  final _homeLedgerKeys = {
    OfflineRecordKind.accounting: GlobalKey(),
    OfflineRecordKind.points: GlobalKey(),
  };
  final _homePreviews =
      <(OfflineRecordKind, String), Future<List<Map<String, dynamic>>>>{};
  final _homeScheduleKey = GlobalKey();
  final _ledgerSearch = TextEditingController();
  Timer? _searchDelay;
  bool? _positiveEntry;
  String? _entryCategory;
  DateTime? _newEntryDate;
  Future<({num positive, num negative})>? _entryTotals;
  late Future<OfflineHomeSummary> _home = _controller.readHome(DateTime.now());
  Map<String, dynamic>? _parent;
  late Future<List<Map<String, dynamic>>> _rows = _read();
  int _offset = 0;
  bool _openingEntry = false;
  bool _openingMemory = false;
  bool _exportingDevice = false;

  Future<List<Map<String, dynamic>>> _read({bool refreshTotals = true}) {
    final parentId = _parent?['id'] as String?;
    final keyword = _ledgerSearch.text.trim().toLowerCase();
    final loc = AppLocalizations.of(context)!;
    final categorySearchKeys = <String>{
      if (_kind.isEntry && keyword.isNotEmpty)
        for (final key in _entryCategories)
          if (RecordCategories.label(loc, key).toLowerCase().contains(keyword))
            key,
    };
    if (refreshTotals && _kind.isEntry && parentId != null) {
      _entryTotals = _controller.ledgerFilterTotals(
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
    } else if (!_kind.isEntry) {
      _entryTotals = null;
    }
    return _controller.read(
      _kind,
      parentId: parentId,
      offset: _offset,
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

  void _section(OfflineRecordKind kind, [Map<String, dynamic>? parent]) {
    _searchDelay?.cancel();
    _ledgerSearch.clear();
    setState(() {
      _atHome = false;
      _positiveEntry = null;
      _entryCategory = null;
      _newEntryDate = null;
      _kind = kind;
      _parent = parent;
      _offset = 0;
      if (kind != OfflineRecordKind.calendar &&
          kind != OfflineRecordKind.memories) {
        _rows = _read();
      }
    });
    if (kind == OfflineRecordKind.memories) _showMemory(refresh: true);
  }

  void _page(int position, {bool refreshTotals = true}) {
    if (_kind == OfflineRecordKind.memories) {
      _memory.reload();
      return;
    }
    setState(() {
      _offset = position;
      _rows = _read(refreshTotals: refreshTotals);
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
      if (snapshot.hasError) {
        return Center(
          child: WidgetsLoadError(onRetry: () => _openPage(PageType.home)),
        );
      }
      final data = snapshot.data;
      if (data == null) return const Center(child: CircularProgressIndicator());
      return RefreshIndicator(
        onRefresh: () async {
          _openPage(PageType.home);
          try {
            await _home;
          } catch (_) {
            // The FutureBuilder presents the error and retry.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: Insets.all12,
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TodayLifeOverviewCard(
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
                          : () => _quickAdd(
                              OfflineRecordKind.points,
                              data.points!,
                            ),
                    ),
                    Gaps.h16,
                    TodayScheduleCard(
                      key: _homeScheduleKey,
                      isExpanded: _homeScheduleExpanded,
                      onExpansionChanged: (value) {
                        setState(() => _homeScheduleExpanded = value);
                      },
                      offlineEvents: data.events,
                      onOfflineComplete: (event) =>
                          _completeHomeEvent(event, data),
                      onOpenOfflineCalendar: () =>
                          _openPage(PageType.personalEvent),
                    ),
                    Gaps.h16,
                    _homeLedger(OfflineRecordKind.accounting, data),
                    Gaps.h16,
                    _homeLedger(OfflineRecordKind.points, data),
                  ],
                ),
              ),
            ),
          ],
        ),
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
      loadAccounts: ({required search, cursor, selectedId}) async {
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
              account != null &&
              !rows
                  .take(ControllerOfflineRecords.pageSize)
                  .any((row) => row['id'] == id))
            account,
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
      },
      onChanged: (option) async {
        await _controller.selectHomeLedger(kind, option?.id);
        if (mounted && _atHome) _openPage(PageType.home);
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
    final choice = await showEventCompletionSheet(
      context,
      eventName: event.name,
      accountingAccountName: _homeAccountName(home.accounting),
      accountingCurrency: home.currency,
      pointAccountName: _homeAccountName(home.points),
    );
    if (!mounted || !_atHome || choice == null) return;
    try {
      await _controller.completeWithRecords(
        id: event.id,
        recordedAt: choice.recordedAt,
        addToMemory: choice.addToMemory,
        accountingId: parseOptionalStringValue(home.accounting?['id']),
        pointsId: parseOptionalStringValue(home.points?['id']),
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
    _searchDelay = Timer(const Duration(milliseconds: 250), () => _page(0));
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
                _page(0);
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
                onPressed: () => _page(_offset),
                child: Text(loc.retry),
              ),
          ],
        );
      },
    );
  }

  Future<void> _chooseNewEntryDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _newEntryDate ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (mounted && selected != null && _kind.isEntry) {
      setState(() => _newEntryDate = selected);
    }
  }

  Future<void> _exportDevice() async {
    if (_exportingDevice) return;
    final loc = AppLocalizations.of(context)!;
    final exporter = context.read<ServiceExportPlatform>();
    _exportingDevice = true;
    try {
      final rows = await _controller.readDeviceExport();
      await ServicePersonalData().exportDevice(
        email: widget.profile.account,
        rows: rows,
        confirmAccess: () => widget.access.confirmActive(widget.profile),
        exporter: exporter,
        loc: loc,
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
    final service = ServiceOfflineGame(widget.access, widget.profile);
    final manage = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (gameContext) => WidgetsOfflineGameLease(
          service: service,
          child: PageGameList.offline(
            offline: service,
            onOfflineManage: () => Navigator.pop(gameContext, true),
          ),
        ),
      ),
    );
    if (manage != true || !mounted) return;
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
    if (questionGame == null || !mounted || !service.isUnlocked) return;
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
    Widget editor(Map<String, dynamic>? detail) => _OfflineRecordEditor(
      kind: kind,
      row: detail,
      accountCategory: kind.isLedger ? _ledgerCategory(kind) : null,
      save: (fields) =>
          _controller.save(kind, fields, id: id, parentId: parentId),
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
    if (saved == true && mounted) _page(0);
  }

  void _chooseLedgerCategory(int index) {
    final category = ModelLedgerAccountCategory.visible[index];
    if (!_kind.isLedger || _ledgerCategory(_kind) == category) return;
    setState(() {
      _ledgerCategories[_kind] = category;
      _offset = 0;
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
        _page(0);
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
    EventItem? fromMemory,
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
              : fromMemory != null
              ? _kind != OfflineRecordKind.memories
              : _kind != kind || !identical(_parent, parent))) {
        return;
      }
      final draft = fromMemory == null
          ? detail
          : {
              ...?detail,
              'description': fromMemory.name,
              if (fromMemory.startDate != null)
                'date': fromMemory.startDate!.toIso8601String(),
            };
      final now = id == null && !fromHome && fromMemory == null
          ? _newEntryDate ?? DateTime.now()
          : DateTime.now();
      Future<void> save(Map<String, Object?> fields) => _controller.save(
        kind,
        {...fields, if (fromMemory != null) 'event_id': fromMemory.id},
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
        _openPage(PageType.home);
      } else if (saved != null &&
          mounted &&
          _kind == kind &&
          identical(_parent, parent)) {
        _page(id == null ? 0 : _offset);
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
      if (mounted) _page(0);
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
    OfflineRecordKind.translation =>
      '${loc.myQuestions} · ${loc.translationTitle}',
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
    bool full = false,
    EventItem? event,
  }) => WidgetsMemoryCard(
    controllerEvent: null,
    eventViewModel: EventViewModel.buildEventViewModel(
      event: event ?? EventItem.fromJson(json: row),
      parentLocation: '',
      canDelete: true,
      showSubEvents: full,
      loc: loc,
      tableName: TableNames.memoryTrace,
    ),
    tableName: TableNames.memoryTrace,
    offline: true,
    onOpenMap: null,
    onOpenLink: null,
    onTap: open,
    onCopy: () => _copyMemory(row),
    onAccounting: () => _addLedgerFromMemory(row, OfflineRecordKind.accounting),
    onPoints: () => _addLedgerFromMemory(row, OfflineRecordKind.points),
    showSubEvents: full,
    showFullDescription: full,
    trailing: trailing,
  );

  Future<void> _copyMemory(Map<String, dynamic> row) async {
    final loc = AppLocalizations.of(context)!;
    final notifications = context.read<ControllerNotification?>();
    final destination = await showEventCopyDestinationSheet(context, const [
      EventCopyDestination.calendar,
      EventCopyDestination.memory,
    ]);
    if (destination == null ||
        !mounted ||
        _kind != OfflineRecordKind.memories) {
      return;
    }
    final calendar = ControllerOfflineCalendar(
      _controller,
      notifications: notifications,
    );
    try {
      final source = await _controller.readDetail(
        OfflineRecordKind.memories,
        row['id'] as String,
      );
      if (!mounted || _kind != OfflineRecordKind.memories) return;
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

  Future<void> _addLedgerFromMemory(
    Map<String, dynamic> row,
    OfflineRecordKind kind,
  ) async {
    final loc = AppLocalizations.of(context)!;
    try {
      final (detail, home) = await (
        _controller.readDetail(OfflineRecordKind.memories, row['id'] as String),
        _controller.readHome(DateTime.now()),
      ).wait;
      if (!mounted || _kind != OfflineRecordKind.memories) return;
      final account = kind == OfflineRecordKind.points
          ? home.points
          : home.accounting;
      final id = parseOptionalStringValue(account?['id']);
      if (account == null || id == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.selectAccount)));
        return;
      }
      await _editLedgerEntry(
        kind.child!,
        account,
        id,
        null,
        fromMemory: EventItem.fromJson(json: detail),
      );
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
        editor: (detail) => AlertDialog(
          scrollable: true,
          content: SizedBox(
            width: 580,
            child: _memoryCard(loc, detail, full: true),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(loc.close),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialog);
                _edit(row);
              },
              child: Text(loc.edit),
            ),
          ],
        ),
      );
    },
  );

  Widget _questionCard(AppLocalizations loc, Map<String, dynamic> row) {
    final status = row['is_active'] == false
        ? loc.inactiveQuestion
        : loc.activeQuestion;
    final group = row['question_group'] ?? row['group'];
    return WidgetsMyGameQuestionCard(
      key: ValueKey(row['id']),
      title: '${row[_kind.title] ?? ''}',
      details: Text(
        [
          if (_kind == OfflineRecordKind.social) ...[
            if (row['category'] != null) '${row['category']}',
            if (row['scene'] != null) '${row['scene']}',
          ] else ...[
            if (group != null) '${loc.questionGroup}: $group',
            '${loc.gameLevel}: ${row['level'] ?? 1}',
          ],
          '${loc.questionStatus}: $status',
        ].join('\n'),
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: _rowActions(loc, row),
      onTap: () => _edit(row),
    );
  }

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

  Widget? _pageActions(BuildContext context, {required bool next}) {
    if (_offset == 0 && !next) return null;
    final labels = MaterialLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_offset > 0)
          IconButton(
            tooltip: labels.previousPageTooltip,
            onPressed: () => _page(
              _offset - ControllerOfflineRecords.pageSize,
              refreshTotals: false,
            ),
            icon: const Icon(Icons.chevron_left),
          ),
        if (next)
          IconButton(
            tooltip: labels.nextPageTooltip,
            onPressed: () => _page(
              _offset + ControllerOfflineRecords.pageSize,
              refreshTotals: false,
            ),
            icon: const Icon(Icons.chevron_right),
          ),
      ],
    );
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
            child: _memory.loading
                ? const Center(child: CircularProgressIndicator())
                : _memory.events.isEmpty
                ? Center(
                    child: _memory.error != null
                        ? TextButton(
                            onPressed: _memory.reload,
                            child: Text(loc.retry),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(loc.memoryTraceZero),
                              if (_memory.hasFilters)
                                TextButton(
                                  onPressed: _memory.clear,
                                  child: Text(loc.clear),
                                ),
                            ],
                          ),
                  )
                : WidgetsMemoryTimelineList(
                    key: PageStorageKey((
                      filter.keywords,
                      filter.startDate,
                      filter.endDate,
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
      if (mounted && _kind == OfflineRecordKind.accounting) _page(_offset);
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
      appBar: MainPageBar(
        pageSelector: PageSelectorControl(
          pages: _menu,
          selectedPage: _atHome
              ? PageType.home
              : _kind.isQuestion
              ? PageType.game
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
            if (_kind != OfflineRecordKind.calendar)
              Row(
                children: [
                  if (_parent != null)
                    IconButton(
                      tooltip: loc.close,
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => _section(_kind.parent!),
                    ),
                  Expanded(
                    child: Text(
                      _parent?['account']?.toString() ?? _label(loc, _kind),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _edit(),
                    icon: const Icon(Icons.add),
                    tooltip: loc.add,
                  ),
                  if (_kind == OfflineRecordKind.memories)
                    IconButton(
                      onPressed: _memory.toggleSearch,
                      icon: const Icon(Icons.search),
                      tooltip: loc.searchKeywords,
                    ),
                ],
              ),
            if (_kind.isLedger)
              WidgetsAccountSearchField(
                controller: _ledgerSearch,
                hintText: _kind.isLedger ? loc.accountName : loc.searchKeywords,
                onChanged: _searchLedger,
                onClear: () {
                  _searchDelay?.cancel();
                  _page(0);
                },
              ),
            if (_kind == OfflineRecordKind.calendar)
              Expanded(child: PageOfflineCalendar(records: _controller))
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
                    final visible = rows
                        .take(ControllerOfflineRecords.pageSize)
                        .toList();
                    final footer = _pageActions(
                      context,
                      next: rows.length > visible.length,
                    );
                    final ledgerFormatter = _kind.isEntry
                        ? NumberFormat(
                            _kind.needsCurrency ? '#,##0.####' : '#,##0',
                            loc.localeName,
                          )
                        : null;
                    return ListView(
                      children: [
                        if (_kind.isEntry && _parent != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: _ledgerTotals(_kind.parent!, _parent!),
                          ),
                        if (_kind.isEntry) ...[
                          TextButton.icon(
                            onPressed: _chooseNewEntryDate,
                            icon: const Icon(Icons.calendar_today),
                            label: Text(
                              DateFormat.yMd(
                                loc.localeName,
                              ).format(_newEntryDate ?? DateTime.now()),
                            ),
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
                                    _page(0);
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
                              onPressed: () => _page(_offset),
                              child: Text(loc.retry),
                            ),
                          )
                        else if (rows.isEmpty)
                          Center(child: Text(loc.noData)),
                        for (final row in visible)
                          if (_kind.isQuestion)
                            _questionCard(loc, row)
                          else if (ledgerFormatter != null)
                            _ledgerEntryTile(row, ledgerFormatter)
                          else if (_kind.isLedger)
                            _ledgerAccountCard(loc, row)
                          else
                            ListTile(
                              title: Text('${row[_kind.title] ?? ''}'),
                              onTap: _kind.isLedger
                                  ? () => _section(_kind.child!, row)
                                  : () => _edit(row),
                              trailing: _rowActions(loc, row),
                            ),
                        if (!waiting && !snapshot.hasError) ?footer,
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

class _OfflineRecordEditor extends StatefulWidget {
  const _OfflineRecordEditor({
    required this.kind,
    required this.row,
    required this.save,
    this.accountCategory,
  });
  final OfflineRecordKind kind;
  final Map<String, dynamic>? row;
  final Future<void> Function(Map<String, Object?>) save;
  final AccountCategory? accountCategory;

  @override
  State<_OfflineRecordEditor> createState() => _OfflineRecordEditorState();
}

class _OfflineRecordEditorState extends State<_OfflineRecordEditor> {
  AccountCategory _editableLedgerCategory(Object? value) {
    final category = ModelLedgerAccountCategory.normalize(value);
    return ModelLedgerAccountCategory.visible.contains(category)
        ? category
        : AccountCategory.personal;
  }

  final _form = GlobalKey<FormState>();
  final _fields = <String, Object?>{};
  bool _saving = false;
  bool _failed = false;
  late final _choices =
      (widget.row?['choices'] as List?)?.whereType<Map>().toList() ?? [];
  late var _best = _choices
      .indexWhere((choice) => choice['is_best'] == true)
      .clamp(0, 2);
  OfflineRecordKind get _kind => widget.kind;

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    final data = OfflineRecordDraft.encode(
      _kind,
      _fields,
      previous: widget.row,
      bestChoice: _best,
    );
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.save(data);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final row = widget.row;
    return AlertDialog(
      title: Text(row == null ? loc.add : loc.edit),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(
                  _kind.title,
                  _kind.isLedger
                      ? loc.accountName
                      : _kind == OfflineRecordKind.social
                      ? loc.activityName
                      : loc.question,
                ),
                if (_kind.isLedger)
                  DropdownButtonFormField<AccountCategory>(
                    initialValue: widget.row == null
                        ? widget.accountCategory ?? AccountCategory.personal
                        : _editableLedgerCategory(widget.row?['category']),
                    decoration: InputDecoration(labelText: loc.categoryLabel),
                    items: [
                      for (final category in ModelLedgerAccountCategory.visible)
                        DropdownMenuItem(
                          value: category,
                          child: Text(
                            category == AccountCategory.personal
                                ? loc.accountPersonal
                                : _kind == OfflineRecordKind.points
                                ? loc.pointGroup
                                : loc.accountProject,
                          ),
                        ),
                    ],
                    onChanged: _saving ? null : (_) {},
                    onSaved: (category) => _fields['category'] = category?.name,
                  ),
                if (_kind.needsCurrency)
                  _field(
                    'main_currency',
                    loc.currencyLabel,
                    initialFallback: 'TWD',
                    parse: (text) =>
                        RegExp(r'^[A-Z]{3}$').hasMatch(text.toUpperCase())
                        ? text.toUpperCase()
                        : null,
                  ),
                if (_kind.isQuestion && _kind != OfflineRecordKind.social) ...[
                  _field('answer', loc.correctAnswer, lines: 2),
                  _field('group', loc.questionGroup),
                  if (_kind == OfflineRecordKind.grammar)
                    _field('options', loc.offlineOptions),
                ],
                if (_kind == OfflineRecordKind.social) ...[
                  _field('scene', loc.description, lines: 3),
                  _field('category', loc.categoryLabel),
                  for (var i = 0; i < 3; i++)
                    _field(
                      'option_$i',
                      '${loc.answerOptions} ${i + 1}',
                      initialFallback: i < _choices.length
                          ? '${_choices[i]['option_text'] ?? ''}'
                          : '',
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _best,
                    decoration: InputDecoration(labelText: loc.correctAnswer),
                    items: [
                      for (var i = 0; i < 3; i++)
                        DropdownMenuItem(value: i, child: Text('${i + 1}')),
                    ],
                    onChanged: _saving ? null : (value) => _best = value ?? 0,
                  ),
                ],
                if (_kind.isQuestion)
                  _field(
                    'level',
                    loc.gameLevel,
                    initialFallback: '1',
                    keyboard: TextInputType.number,
                    parse: (text) {
                      final level = int.tryParse(text);
                      return level != null && level > 0 ? level : null;
                    },
                  ),
                if (_failed) Text(loc.unknownError),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(onPressed: _saving ? null : _save, child: Text(loc.save)),
      ],
    );
  }

  Widget _field(
    String key,
    String label, {
    bool required = true,
    int lines = 1,
    String? initial,
    String initialFallback = '',
    TextInputType? keyboard,
    Object? Function(String)? parse,
  }) {
    final loc = AppLocalizations.of(context)!;
    final existing = initial ?? widget.row?[key]?.toString();
    return TextFormField(
      initialValue: existing == null || existing.isEmpty
          ? initialFallback
          : existing,
      decoration: InputDecoration(labelText: label),
      enabled: !_saving,
      maxLines: lines,
      keyboardType: keyboard,
      validator: (raw) {
        final text = raw?.trim() ?? '';
        if (text.isEmpty) return required ? loc.offlineInvalidValue : null;
        return parse != null && parse(text) == null
            ? loc.offlineInvalidValue
            : null;
      },
      onSaved: (raw) {
        final text = raw?.trim() ?? '';
        _fields[key] = parse == null
            ? text
            : text.isEmpty
            ? null
            : parse(text);
      },
    );
  }
}
