import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/record_statistics/model_ledger_explorer_page.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/accounting/model_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/nlp.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';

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

  ControllerAccountingDetail({
    required this._service,
    required this.auth,
    required this.accountId,
    this.onRecordsChanged,
  }) : _accountKey = _scopeKey(auth) {
    auth?.addListener(_onAuthChanged);
  }

  final String currentType = 'balance';

  List<ModelAccountingDetail> todayRecords = [];
  num? total;
  String? _currentCurrency;
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = false;
  LedgerExplorerFilter _explorerFilter = const LedgerExplorerFilter();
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

  /*更新 auth 物件*/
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
    total = null;
    isLoading = false;
    isLoadingMore = false;
    hasMore = false;
    _explorerOffset = null;
    explorerTotals = null;
    explorerError = null;
    recordsRevision++;
    explorerLatest = null;
    if (notify) notifyListeners();
  }

  /*取得明細資料*/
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

  /*取得明細資料*/
  Future<void> _loadToday(int generation, {String? inputAccountId}) async {
    final request = ++_requestId;
    final filter = _explorerFilter;
    final target = inputAccountId ?? accountId;
    final retainRows = target == accountId ? todayRecords.length : 0;
    isLoadingMore = false;
    isLoading = true;
    explorerError = null;
    notifyListeners();
    try {
      if (!_isCurrent(generation, request)) return;
      final page = await readLedgerRefreshWindow(
        keepRows: retainRows,
        isCurrent: () => _isCurrent(generation, request),
        reader: (offset) => _service.fetchExplorerPage(
          accountId: target,
          type: currentType,
          filter: filter,
          offset: offset,
        ),
      );
      if (page == null || !_isCurrent(generation, request)) return;
      todayRecords = page.rows;
      _explorerOffset = page.nextOffset;
      hasMore = _explorerOffset != null;
      explorerTotals = page.totals;
      explorerLatest = page.latest;
      total = page.accountTotal;
    } catch (error) {
      if (_isCurrent(generation, request)) {
        explorerError = error;
        rethrow;
      }
    } finally {
      if (_isCurrent(generation, request)) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  /*取得更多明細資料*/
  Future<void> loadMore({String? inputAccountId}) async {
    final startOffset = _explorerOffset;
    if (notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        !hasMore ||
        startOffset == null ||
        !_isCurrent(_accountGeneration)) {
      return;
    }
    final generation = _accountGeneration;
    final request = _requestId;
    final filter = _explorerFilter;
    isLoadingMore = true;
    notifyListeners();
    try {
      final seen = todayRecords.map((record) => record.id).toSet();
      var offset = startOffset;
      while (_isCurrent(generation, request)) {
        final page = await _service.fetchExplorerPage(
          accountId: inputAccountId ?? accountId,
          type: currentType,
          filter: filter,
          offset: offset,
        );
        if (!_isCurrent(generation, request)) return;
        final appended = page.rows
            .where((record) => seen.add(record.id))
            .toList();
        final next = page.nextOffset;
        if (next != null && next <= offset) {
          throw const FormatException('Invalid ledger page continuation');
        }
        if (appended.isNotEmpty || next == null) {
          todayRecords = [...todayRecords, ...appended];
          _explorerOffset = next;
          hasMore = next != null;
          return;
        }
        offset = next;
      }
    } catch (_) {
      if (_isCurrent(generation, request)) rethrow;
    } finally {
      if (_isCurrent(generation, request)) {
        isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  String? get currentCurrency {
    return _currentCurrency;
  }

  set currentCurrency(String? value) {
    if (notifierDisposed || _currentCurrency == value) return;
    _currentCurrency = value;
    notifyListeners();
  }

  /*解析語音字串*/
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

  bool Function() captureWriteScope() {
    final generation = _accountGeneration;
    return () => _isCurrent(generation);
  }

  Future<void> _refreshAfterSave({String? inputAccountId}) async {
    try {
      await loadToday(inputAccountId: inputAccountId, force: true);
    } catch (_) {
      // The write already succeeded; the list exposes a read-only retry.
    }
  }

  /*寫入多筆明細資料*/
  Future<void> commitRecords(
    List<AccountingPreview> previews, {
    String? inputAccountId,
    bool reloadDetails = true,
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

    if (reloadDetails) {
      await _refreshAfterSave(inputAccountId: inputAccountId ?? accountId);
    }
  }

  /*更新單筆 accounting_detail*/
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
    await _refreshAfterSave();
  }

  /*刪除單筆 accounting_detail*/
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
