import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/accounting/model_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/model_record_history.dart';
import 'package:life_pilot/utils/model_record_history_page.dart';
import 'package:life_pilot/utils/nlp.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/utils/record_categories.dart';

class ControllerAccountingDetail extends SafeChangeNotifier {
  final ServiceAccounting _service;
  ControllerAuth? auth;
  ModelPersonalDataScope? _accountKey;
  int _accountGeneration = 0;
  int _requestId = 0;
  RefreshRequestCoordinator _loads = RefreshRequestCoordinator();
  String? _loadAccountId;
  final String accountId;
  final void Function()? onRecordsChanged;
  final bool loadAllRecords;
  num? currentExchangeRate;

  ControllerAccountingDetail({
    required this._service,
    required this.auth,
    required this.accountId,
    this.onRecordsChanged,
    this.loadAllRecords = false,
    this.currentExchangeRate,
  }) : _accountKey = _scopeKey(auth) {
    auth?.addListener(_onAuthChanged);
  }

  final String currentType = 'balance';

  List<ModelAccountingDetail> todayRecords = [];
  num todayTotal = 0;
  num? total;
  String? _currentCurrency;
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = false;
  DateTime? _nextRecordDate;
  LedgerExplorerFilter? _explorerFilter;
  int? _explorerOffset;
  LedgerExplorerTotals? explorerTotals;
  ModelAccountingDetail? explorerLatest;
  Object? explorerError;
  int recordsRevision = 0;

  Future<void> explore(LedgerExplorerFilter filter) async {
    if (notifierDisposed) return;
    _explorerFilter = filter;
    _explorerOffset = null;
    explorerTotals = null;
    explorerError = null;
    todayRecords = [];
    hasMore = false;
    isLoadingMore = false;
    try {
      await loadToday(force: true);
    } catch (_) {
      // The active request exposes an inline retry; obsolete requests are ignored.
    }
  }

  static ModelPersonalDataScope _scopeKey(ControllerAuth? auth) =>
      ModelPersonalDataScope(
        account: auth?.currentAccount,
        storage: auth?.preferredStorage,
        revision: auth?.personalDataRevision ?? 0,
      );

  bool _isCurrent(int generation, [int? request]) =>
      !notifierDisposed &&
      generation == _accountGeneration &&
      _accountKey == _scopeKey(auth) &&
      (request == null || request == _requestId);

  void _onAuthChanged() {
    final current = auth;
    if (current != null) updateAuth(current);
  }

  @override
  void dispose() {
    auth?.removeListener(_onAuthChanged);
    super.dispose();
  }

  void updateAuth(ControllerAuth nextAuth, {bool notify = true}) {
    if (notifierDisposed) return;
    final nextAccount = _scopeKey(nextAuth);
    if (!identical(auth, nextAuth)) {
      auth?.removeListener(_onAuthChanged);
      nextAuth.addListener(_onAuthChanged);
    }
    auth = nextAuth;
    if (_accountKey == nextAccount) return;
    _accountKey = nextAccount;
    _accountGeneration++;
    _requestId++;
    _loads = RefreshRequestCoordinator();
    _loadAccountId = null;
    todayRecords = [];
    todayTotal = 0;
    total = null;
    isLoading = false;
    isLoadingMore = false;
    hasMore = false;
    _nextRecordDate = null;
    _explorerOffset = null;
    explorerTotals = null;
    explorerError = null;
    recordsRevision++;
    explorerLatest = null;
    if (notify) notifyListeners();
  }

  Future<void> loadToday({String? inputAccountId, bool force = false}) {
    final generation = _accountGeneration;
    if (!_isCurrent(generation)) return Future<void>.value();
    final targetAccountId = inputAccountId ?? accountId;
    if (_loadAccountId != targetAccountId) {
      _loads = RefreshRequestCoordinator();
      _loadAccountId = targetAccountId;
    }
    final loads = _loads;
    if (force && loads.isRunning) _requestId++;
    return loads.run(() async {
      if (!_isCurrent(generation) || !identical(_loads, loads)) return;
      await _loadToday(generation, inputAccountId: inputAccountId);
    }, force: force);
  }

  Future<void> _loadToday(int generation, {String? inputAccountId}) async {
    final request = ++_requestId;
    isLoadingMore = false;
    isLoading = true;
    explorerError = null;
    notifyListeners();
    final targetAccountId = inputAccountId ?? accountId;
    try {
      if (!_isCurrent(generation, request)) return;
      final filter = _explorerFilter;
      if (filter != null) {
        final page = await _service.fetchExplorerPage(
          accountId: targetAccountId,
          type: currentType,
          filter: filter,
          offset: 0,
        );
        if (!_isCurrent(generation, request)) return;
        todayRecords = page.rows;
        _explorerOffset = page.nextOffset;
        hasMore = _explorerOffset != null;
        explorerTotals = page.totals;
        explorerLatest = page.latest;
        total = page.accountTotal;
        return;
      }
      final window = ModelRecordHistory.windowEndingAt(
        DateTime.now(),
        allRecords: loadAllRecords,
      );
      final page = await _service.fetchRecordsPage(
        accountId: targetAccountId,
        type: currentType,
        dateFrom: window.start,
        dateTo: window.end,
        includeLatestFallback: !loadAllRecords,
        includeReservedRecords: true,
      );
      if (!_isCurrent(generation, request)) return;
      todayRecords = page.rows;
      _nextRecordDate = loadAllRecords ? null : page.nextDate;
      hasMore = !loadAllRecords && page.hasMore;
      _sortAndDeduplicate();
      _calculateTotals(inputAccountId: inputAccountId);
    } catch (error) {
      if (_isCurrent(generation, request)) {
        if (_explorerFilter != null) {
          explorerError = error;
          explorerTotals = null;
        }
        rethrow;
      }
    } finally {
      if (_isCurrent(generation, request)) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore({String? inputAccountId}) async {
    if (notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        !hasMore ||
        (_explorerFilter == null
            ? _nextRecordDate == null
            : _explorerOffset == null) ||
        !_isCurrent(_accountGeneration)) {
      return;
    }
    final generation = _accountGeneration;
    final request = _requestId;
    final nextDate = _nextRecordDate;
    isLoadingMore = true;
    notifyListeners();
    final targetAccountId = inputAccountId ?? accountId;
    try {
      if (!_isCurrent(generation, request)) return;
      final filter = _explorerFilter;
      if (filter != null) {
        final page = await _service.fetchExplorerPage(
          accountId: targetAccountId,
          type: currentType,
          filter: filter,
          offset: _explorerOffset!,
        );
        if (!_isCurrent(generation, request)) return;
        final seen = todayRecords.map((record) => record.id).toSet();
        todayRecords = [
          ...todayRecords,
          ...page.rows.where((record) => seen.add(record.id)),
        ];
        _explorerOffset = page.nextOffset;
        hasMore = _explorerOffset != null;
        return;
      }
      final page = await readNextNonDuplicateHistoryPage(
        cursor: nextDate!,
        existingIds: todayRecords.map((record) => record.id),
        idOf: (record) => record.id,
        shouldContinue: () => _isCurrent(generation, request),
        read: (cursor) {
          final window = ModelRecordHistory.windowEndingAt(cursor);
          return _service.fetchRecordsPage(
            accountId: targetAccountId,
            type: currentType,
            dateFrom: window.start,
            dateTo: window.end,
            // Reserved balance rows are already pinned on the first page.
            includeReservedRecords: false,
          );
        },
      );
      if (!_isCurrent(generation, request) || page == null) return;
      todayRecords = [...todayRecords, ...page.rows];
      _nextRecordDate = page.nextDate;
      _sortAndDeduplicate();
      hasMore = page.hasMore;
    } catch (_) {
      if (_isCurrent(generation, request)) rethrow;
    } finally {
      if (_isCurrent(generation, request)) {
        isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  void _sortAndDeduplicate() {
    todayRecords = ModelRecordHistory.ordered(
      todayRecords,
      idOf: (record) => record.id,
      dateOf: (record) => record.localTime,
      pinnedFirst: (record) =>
          record.primaryCategory == RecordCategories.reserved,
    );
  }

  void _calculateTotals({String? inputAccountId}) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    todayTotal = todayRecords
        .where(
          (r) =>
              r.currency == _currentCurrency && r.localTime.isAfter(todayStart),
        )
        .fold(0, (s, r) => s + r.value);
    total = todayRecords.isEmpty ? 0 : todayRecords.first.balance;
  }

  String? get currentCurrency {
    return _currentCurrency;
  }

  set currentCurrency(String? value) {
    if (notifierDisposed || _currentCurrency == value) return;
    _currentCurrency = value;
    notifyListeners();
  }

  List<AccountingPreview> parseFromSpeech(
    String text,
    String? currency,
    num? exchangeRate,
  ) {
    final results = NLP.parseForSubmission(text);

    return results
        .map(
          (r) => AccountingPreview(
            description: r.description,
            value: r.value,
            currency: currency,
            exchangeRate: exchangeRate,
          ),
        )
        .toList();
  }

  Future<void> commitRecords(
    List<AccountingPreview> previews, {
    String? inputAccountId,
  }) async {
    final generation = _accountGeneration;
    if (previews.isEmpty || !_isCurrent(generation)) return;
    await _service.insertRecordsBatch(
      accountId: inputAccountId ?? accountId,
      type: currentType,
      records: previews,
      currency: previews.first.currency,
    );

    if (!_isCurrent(generation)) return;
    recordsRevision++;
    if (inputAccountId == null || inputAccountId == accountId) {
      onRecordsChanged?.call();
    }
    await auth?.refreshSubscriptionResource('accounting_detail');
    if (!_isCurrent(generation)) return;

    await loadToday(inputAccountId: inputAccountId ?? accountId, force: true);
  }

  // 更新單筆 accounting_detail
  Future<void> updateAccountingDetail(AccountingPreview preview) async {
    final generation = _accountGeneration;
    if (!_isCurrent(generation) ||
        preview.id == null ||
        preview.currency == null) {
      return;
    }
    // 呼叫後端 RPC
    await _service.updateAccountingDetail(
      detailId: preview.id!,
      newValue: preview.value,
      newCurrency: preview.currency!,
      newDescription: preview.description,
      newDate: preview.date ?? DateTime.now(),
      newPrimaryCategory: preview.primaryCategory,
      newSecondaryCategory: preview.secondaryCategory,
    );
    if (!_isCurrent(generation)) return;
    recordsRevision++;
    onRecordsChanged?.call();
    await loadToday(force: true);
  }

  Future<void> deleteAccountingDetail(String detailId) async {
    final generation = _accountGeneration;
    if (!_isCurrent(generation)) return;
    await _service.deleteAccountingDetail(detailId: detailId);
    if (!_isCurrent(generation)) return;
    recordsRevision++;
    onRecordsChanged?.call();
    await auth?.refreshSubscriptionResource('accounting_detail');
    if (!_isCurrent(generation)) return;
    await loadToday(force: true);
  }
}
