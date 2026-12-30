import 'dart:async';

import 'package:life_pilot/utils/logger.dart';

import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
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
  bool _hasManualDefaults = false;

  Future<ModelAccountingDetail?> readManualEntryDefaults() async {
    final current = captureWriteScope();
    if (!current()) return null;
    // Defaults do not depend on keyword, category or direction filters.
    if (_hasManualDefaults) return explorerLatest;
    final pending = _loads.pending;
    if (pending != null) {
      await pending;
    } else {
      await loadToday();
    }
    return current() ? explorerLatest : null;
  }

  Object? explorerError;
  Object? appendError;
  bool _requestedMore = false;
  LedgerAccountFooter get pageFooter => LedgerAccountFooter.fromPage(
    hasRows: todayRecords.isNotEmpty,
    readingFirstPage: isLoading || explorerError != null,
    hasMore: hasMore,
    requestedMore: _requestedMore,
    readingMore: isLoadingMore,
    appendFailed: appendError != null,
  );
  int recordsRevision = 0;
  Object _viewportRevision = Object();
  int _keepMutationRows = 0;
  Object get viewportRevision => _viewportRevision;

  Future<void> retryExplorer() => explore(_explorerFilter);

  Future<void> explore(LedgerExplorerFilter filter) async {
    if (notifierDisposed) return;
    final changed = !_explorerFilter.sameQueryAs(filter);
    _explorerFilter = filter;
    if (changed) {
      _requestId++;
      _keepMutationRows = 0;
      _viewportRevision = Object();
      _explorerOffset = null;
      explorerTotals = null;
      explorerError = null;
      todayRecords = [];
      hasMore = false;
      isLoadingMore = false;
      notifyListeners();
    }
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
    _keepMutationRows = 0;
    _requestId++;
    _viewportRevision = Object();
    _loads = RefreshRequestCoordinator();
    todayRecords = [];
    total = null;
    isLoading = false;
    isLoadingMore = false;
    hasMore = false;
    _explorerOffset = null;
    explorerTotals = null;
    explorerError = null;
    recordsRevision++;
    appendError = null;
    _requestedMore = false;
    explorerLatest = null;
    _hasManualDefaults = false;
    if (notify) notifyListeners();
  }

  /*取得明細資料*/
  Future<void> loadToday({bool force = false}) {
    final generation = _accountGeneration;
    if (!_isCurrent(generation)) return Future<void>.value();
    final loads = _loads;
    if (force && loads.isRunning) _requestId++;
    return loads.run(() async {
      if (!_isCurrent(generation) || !identical(_loads, loads)) return;
      await _loadToday(generation);
    }, force: force);
  }

  /*取得明細資料*/
  Future<void> _loadToday(int generation) async {
    final request = ++_requestId;
    final filter = _explorerFilter;
    final retainRows = _keepMutationRows > todayRecords.length
        ? _keepMutationRows
        : todayRecords.length;
    isLoadingMore = false;
    isLoading = true;
    explorerError = null;
    appendError = null;
    _requestedMore = false;
    notifyListeners();
    try {
      if (!_isCurrent(generation, request)) return;
      final page = await readLedgerRefreshWindow(
        keepRows: retainRows,
        isCurrent: () => _isCurrent(generation, request),
        reader: (offset) => _service.fetchExplorerPage(
          accountId: accountId,
          type: currentType,
          filter: filter,
          offset: offset,
        ),
      );
      if (page == null || !_isCurrent(generation, request)) return;
      todayRecords = page.rows;
      _keepMutationRows = 0;
      _explorerOffset = page.nextOffset;
      hasMore = _explorerOffset != null;
      explorerTotals = page.totals;
      explorerLatest = page.latest;
      _hasManualDefaults = true;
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
  Future<void> loadMore() async {
    final startOffset = _explorerOffset;
    if (notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        explorerError != null ||
        !hasMore ||
        startOffset == null ||
        !_isCurrent(_accountGeneration)) {
      return;
    }
    final generation = _accountGeneration;
    final request = _requestId;
    final filter = _explorerFilter;
    isLoadingMore = true;
    appendError = null;
    _requestedMore = true;
    notifyListeners();
    try {
      final seen = todayRecords.map((record) => record.id).toSet();
      var offset = startOffset;
      while (_isCurrent(generation, request)) {
        final page = await _service.fetchExplorerPage(
          accountId: accountId,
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
    } catch (failure) {
      if (_isCurrent(generation, request)) appendError = failure;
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

  Future<void> _refreshAfterSave() async {
    try {
      await loadToday(force: true);
    } catch (_) {
      // The write already succeeded; the list exposes a read-only retry.
    }
  }

  /*寫入多筆明細資料*/
  Future<void> commitRecords(
    List<AccountingPreview> previews, {
    bool reloadDetails = true,
  }) async {
    final generation = _accountGeneration;
    if (previews.isEmpty || !_isCurrent(generation)) return;
    await _service.insertRecordsBatch(
      accountId: accountId,
      type: currentType,
      records: previews,
      currency: previews.first.currency,
    );

    if (!_isCurrent(generation)) return;
    _hasManualDefaults = false;
    recordsRevision++;
    onRecordsChanged?.call();
    if (!_isCurrent(generation)) return;

    final usageRefresh = auth?.refreshSubscriptionResource('accounting_detail');
    if (usageRefresh != null) unawaited(usageRefresh);
    if (reloadDetails) {
      unawaited(_refreshAfterSave());
    }
  }

  /*更新單筆 accounting_detail*/
  Future<void> updateAccountingDetail(
    AccountingPreview preview, {
    bool reloadDetails = true,
  }) async {
    final generation = _accountGeneration;
    if (!_isCurrent(generation) ||
        preview.id == null ||
        preview.currency == null) {
      return;
    }
    final date = preview.date ?? DateTime.now();
    // 呼叫後端 RPC
    await _service.updateAccountingDetail(
      detailId: preview.id!,
      newValue: preview.value,
      newCurrency: preview.currency!,
      newDescription: preview.description,
      newDate: date,
      newPrimaryCategory: preview.primaryCategory,
      newSecondaryCategory: preview.secondaryCategory,
    );
    if (!_isCurrent(generation)) return;
    _hasManualDefaults = false;
    _reconcileEditedEntry(preview, date);
    recordsRevision++;
    onRecordsChanged?.call();
    if (reloadDetails && _isCurrent(generation)) unawaited(_refreshAfterSave());
  }

  EditorSaveResult editorFeedbackAfterSave(AccountingPreview preview) {
    final scope = captureWriteScope();
    final filter = _explorerFilter;
    bool current() => scope() && filter.sameQueryAs(_explorerFilter);
    return EditorSaveResult(
      isCurrent: current,
      outsideFilter: !filter.prepareMatcher()({
        'date': preview.date ?? DateTime.now(),
        'value': preview.value,
        'description': preview.description,
        'group': preview.secondaryCategory?.trim() ?? '',
        'primary_category': preview.primaryCategory,
      }),
      issues: () async {
        final issue = await editorSaveReadIssue(
          isCurrent: current,
          read: () async {
            await loadToday(force: true);
            return explorerError == null;
          },
        );
        return [?issue];
      }(),
    );
  }

  void _reconcileEditedEntry(AccountingPreview preview, DateTime date) {
    _supersedeExplorerReadForMutation();
    final matches = _explorerFilter.prepareMatcher();
    final group = preview.secondaryCategory?.trim() ?? '';
    final visible = matches({
      'date': date,
      'value': preview.value,
      'description': preview.description,
      'group': group,
      'primary_category': preview.primaryCategory,
    });
    todayRecords = patchLedgerExplorerEntry(
      todayRecords,
      id: preview.id!,
      order: (row) =>
          (id: row.id, category: row.primaryCategory, date: row.date),
      patch: (row) => visible
          ? row.copyWith(
              date: date,
              description: preview.description,
              value: preview.value,
              primaryCategory: preview.primaryCategory,
              secondaryCategory: group,
              currency: preview.currency,
            )
          : null,
    );
  }

  void _supersedeExplorerReadForMutation() {
    if (_keepMutationRows < todayRecords.length) {
      _keepMutationRows = todayRecords.length;
    }
    // Supersede the old snapshot without waiting for a read that may predate the write.
    _requestId++;
    _loads = RefreshRequestCoordinator();
  }

  /*刪除單筆 accounting_detail*/
  Future<bool> deleteAccountingDetail(String detailId) async {
    final generation = _accountGeneration;
    if (!_isCurrent(generation)) return false;
    await _service.deleteAccountingDetail(detailId: detailId);
    if (!_isCurrent(generation)) return false;
    _hasManualDefaults = false;
    _supersedeExplorerReadForMutation();
    todayRecords = todayRecords
        .where((record) => record.id != detailId)
        .toList();
    recordsRevision++;
    onRecordsChanged?.call();
    if (!_isCurrent(generation)) return false;
    unawaited(_refreshAfterSave());
    unawaited(
      auth?.refreshSubscriptionResource('accounting_detail').catchError((
        Object error,
        StackTrace trace,
      ) {
        logger.w(
          'Could not refresh usage after deletion',
          error: error,
          stackTrace: trace,
        );
      }),
    );
    return true;
  }
}
