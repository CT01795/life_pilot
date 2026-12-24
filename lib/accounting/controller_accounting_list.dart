import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/const.dart' show currencyList, TableNames;
import 'package:life_pilot/accounting/controller_ledger_account_images.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/controller_ledger_overview_opening.dart';
import 'package:life_pilot/accounting/controller_ledger_account_browse.dart';
import 'package:life_pilot/accounting/repository_ledger_account_identity.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';

class ControllerAccountingList extends SafeChangeNotifier {
  final overviewOpening = ControllerLedgerOverviewOpening();
  final _imageRevisions = <String, int>{};

  int imageRevision(String accountId) => _imageRevisions[accountId] ?? 0;

  LedgerAccountImages accountImages(String id, bool Function() isCurrent) =>
      ownedLedgerAccountImages(
        auth: auth,
        table: TableNames.accountingAccount,
        accountId: id,
        revision: imageRevision(id),
        isCurrent: isCurrent,
        save: (picked, current) =>
            updateAccountImage(id, picked, isTargetCurrent: current),
      );

  static const accountPageSize = 20;
  final ServiceAccounting _service;
  final Duration requestTimeout;
  final RepositoryLedgerAccountIdentity _identityRepository;
  ControllerAuth? auth;
  ModelPersonalDataScope? _dataScopeKey;
  int _accountGeneration = 0;
  int _listRequest = 0;
  RefreshRequestCoordinator _loads = RefreshRequestCoordinator();
  (String, String)? _loadKey;
  Future<void>? get _loadFuture => _loads.pending;
  Timer? _searchDebounce;
  final _browse = ControllerLedgerAccountBrowse();
  bool _hasLoadedAccounts = false;
  final _accountRefreshes = <String, Object>{};
  int _currencyRevision = 0;

  ControllerAccountingList({
    required this._service,
    required this.auth,
    this.requestTimeout = const Duration(seconds: 30),
    RepositoryLedgerAccountIdentity? identityRepository,
  }) : _identityRepository =
           identityRepository ?? RepositoryLedgerAccountIdentity(),
       _dataScopeKey = _scopeKey(auth) {
    auth?.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final currentAuth = auth;
    if (currentAuth != null) updateAuth(currentAuth);
  }

  @override
  void dispose() {
    _browse.dispose();
    _searchDebounce?.cancel();
    auth?.removeListener(_onAuthChanged);
    super.dispose();
  }

  static ModelPersonalDataScope _scopeKey(ControllerAuth? auth) =>
      ModelPersonalDataScope(
        account: auth?.currentAccount,
        storage: auth?.preferredStorage,
        revision:
            auth?.personalDataRevisionFor(PersonalCleanupModule.accounting) ??
            0,
      );

  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = false;
  bool _requestedMore = false;

  LedgerAccountFooter get accountFooter => LedgerAccountFooter.fromPage(
    hasRows: accounts.isNotEmpty,
    readingFirstPage: isLoading || loadError != null,
    hasMore: hasMore,
    requestedMore: _requestedMore,
    readingMore: isLoadingMore,
    appendFailed: _loadMoreError != null,
  );
  Object? loadError;
  Object? _loadMoreError;
  List<ModelAccountingAccount> accounts = [];
  String searchQuery = '';

  void updateSearchQueryDebounced(String value) {
    _browse.changed();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 280),
      () => applySearchQuery(value),
    );
  }

  /*依據條件尋找記帳的帳戶*/
  Future<void> applySearchQuery(String value) async {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    final normalized = value.trim();
    if (normalized == searchQuery) return;
    _browse.changed();
    searchQuery = normalized;
    await loadAccounts();
  }

  bool _isCurrent(int generation) =>
      !notifierDisposed &&
      generation == _accountGeneration &&
      _dataScopeKey == _scopeKey(auth);

  /// After a detail write, reload only the account already in this list.
  /*更新記帳帳戶*/
  Future<void> refreshAccount(
    String accountId, {
    bool onlyThisAccount = false,
  }) async {
    final generation = _accountGeneration;
    final selectedCategory = category;
    final user = auth?.currentAccount;
    if (!_isCurrent(generation) || user == null || user.isEmpty) return;
    final ticket = Object();
    _accountRefreshes[accountId] = ticket;
    bool current() =>
        _isCurrent(generation) &&
        category == selectedCategory &&
        identical(_accountRefreshes[accountId], ticket);
    try {
      await _loadFuture;
      if (!current() || !accounts.any((row) => row.id == accountId)) return;
      final request = _listRequest;
      final updated = await _service
          .fetchAccountById(user: user, accountId: accountId)
          .timeout(requestTimeout);
      if (!current() || request != _listRequest) return;
      if (updated == null) {
        if (onlyThisAccount) throw StateError('Cannot refresh ledger account');
        return;
      }
      accounts = [
        for (final row in accounts)
          if (row.id == accountId) updated else row,
      ];
      notifyListeners();
    } catch (_) {
      if (current()) {
        if (onlyThisAccount) rethrow;
      }
    } finally {
      if (identical(_accountRefreshes[accountId], ticket)) {
        _accountRefreshes.remove(accountId);
      }
    }
  }

  (String, String)? _publishedQuery;
  ({(String, String) query, int rows})? _identityWindow;

  Future<void> loadAccounts({
    String? inputCategory,
    bool force = false,
    bool preserveWindow = false,
    String? deletedAccountId,
  }) {
    if (notifierDisposed) return Future.value();
    final requestedCategory = inputCategory ?? category;
    final requestedSearchQuery = searchQuery;
    final key = (requestedCategory, requestedSearchQuery);
    final keepWindow =
        _publishedQuery == key &&
        (preserveWindow || deletedAccountId != null || loadError != null);
    final retained = _identityWindow;
    final keepRows = retained != null && retained.query == key
        ? retained.rows
        : keepWindow
        ? accounts.length
        : 0;
    if (keepWindow && deletedAccountId != null) {
      accounts = accounts.where((row) => row.id != deletedAccountId).toList();
    }
    if (_loadKey != key) {
      _loads = RefreshRequestCoordinator();
      _loadKey = key;
    }
    final generation = _accountGeneration;
    final loads = _loads;
    if (force && loads.isRunning) _listRequest++;
    return loads.run(() {
      if (!_isCurrent(generation) || !identical(_loads, loads)) {
        return Future<void>.value();
      }
      final request = ++_listRequest;
      isLoading = true;
      _requestedMore = false;
      isLoadingMore = false;
      _loadMoreError = null;
      loadError = null;
      final future = _loadAccounts(
        auth?.currentAccount ?? '',
        requestedCategory,
        requestedSearchQuery,
        generation,
        request,
        keepRows,
      );
      if (_isCurrent(generation) && request == _listRequest) notifyListeners();
      return future;
    }, force: force);
  }

  Future<void> _loadAccounts(
    String user,
    String requestedCategory,
    String requestedSearchQuery,
    int generation,
    int request,
    int keepRows,
  ) async {
    try {
      // Bound only the read, not create/delete operations. Timeout releases
      // the shared request; its late response cannot publish or block retry.
      bool current() => _isCurrent(generation) && request == _listRequest;
      final loaded =
          await readLedgerAccountRefreshWindow<ModelAccountingAccount>(
            pageSize: accountPageSize,
            keepRows: keepRows,
            isCurrent: current,
            read: (offset, limit) => _service
                .fetchAccounts(
                  user: user,
                  category: requestedCategory,
                  searchQuery: requestedSearchQuery,
                  offset: offset,
                  limit: limit,
                )
                .timeout(requestTimeout),
          );
      if (loaded == null || !current()) return;
      hasMore = loaded.nextOffset != null;
      accounts = loaded.rows.toList(growable: false);
      _publishedQuery = (requestedCategory, requestedSearchQuery);
      _identityWindow = null;
      _hasLoadedAccounts = true;
    } catch (error) {
      if (_isCurrent(generation) && request == _listRequest) {
        loadError = error;
        _hasLoadedAccounts = false;
      }
    } finally {
      if (_isCurrent(generation) && request == _listRequest) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void updateAuth(ControllerAuth nextAuth, {bool notify = true}) {
    final nextScope = _scopeKey(nextAuth);
    if (!identical(auth, nextAuth)) {
      auth?.removeListener(_onAuthChanged);
      nextAuth.addListener(_onAuthChanged);
    }
    auth = nextAuth;
    if (_dataScopeKey == nextScope) return;
    final previous = _dataScopeKey;
    final sameOwnerAndStorage =
        previous != null &&
        previous.account == nextScope.account &&
        previous.storage == nextScope.storage;
    final shouldReload =
        sameOwnerAndStorage && (_hasLoadedAccounts || isLoading);
    _dataScopeKey = nextScope;
    _accountGeneration++;
    _listRequest++;
    _loads = RefreshRequestCoordinator();
    _loadKey = null;
    _searchDebounce?.cancel();
    _searchDebounce = null;
    if (sameOwnerAndStorage) {
      isLoading = false;
      isLoadingMore = false;
      if (shouldReload) {
        unawaited(loadAccounts(force: true, preserveWindow: true));
      }
      return;
    }
    isLoading = false;
    _imageRevisions.clear();
    _identityWindow = null;
    _publishedQuery = null;
    accounts = [];
    hasMore = false;
    _requestedMore = false;
    isLoadingMore = false;
    _loadMoreError = null;
    _hasLoadedAccounts = false;
    loadError = null;
    mainCurrency = null;
    _currentCategory = null;
    if (notify) notifyListeners();
  }

  static String get defaultAccountCurrency => currencyList.first;

  String? mainCurrency;
  String get newAccountCurrency => mainCurrency ?? defaultAccountCurrency;

  String? _currentCategory;
  String get category => _currentCategory == null
      ? AccountCategory.personal.name
      : _currentCategory!;

  /*依照類型載入記帳帳戶*/
  Future<void> setCategory(String category) async {
    if (notifierDisposed || _currentCategory == category) return;
    if (this.category != category) _browse.changed();
    _currentCategory = category;
    _currencyRevision++;
    accounts = [];
    _hasLoadedAccounts = false;
    mainCurrency = null;

    await loadAccounts();
  }

  /// Resolves the currency without owning dialogs or a BuildContext.
  /*取得帳戶的主要幣別*/
  Future<void> loadMainCurrency() async {
    if (notifierDisposed) return;
    final generation = _accountGeneration;
    final revision = _currencyRevision;
    final selectedCategory = category;
    bool isCurrent() =>
        _isCurrent(generation) &&
        revision == _currencyRevision &&
        category == selectedCategory;
    final pending = _loadFuture;
    if (pending != null) {
      await pending;
    } else if (!_hasLoadedAccounts) {
      await loadAccounts(inputCategory: selectedCategory);
    }
    if (!isCurrent()) return;
    if (!_hasLoadedAccounts && loadError != null) throw loadError!;
    final resolved = accounts.isNotEmpty ? accounts.first.currency : 'TWD';
    if (mainCurrency == resolved) return;
    mainCurrency = resolved;
    notifyListeners();
  }

  /*載入更多帳戶*/
  Future<void> loadMoreAccounts() async {
    if (notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        loadError != null ||
        !hasMore) {
      return;
    }
    final generation = _accountGeneration;
    final request = _listRequest;
    final selectedCategory = category;
    final selectedSearchQuery = searchQuery;
    final user = auth?.currentAccount ?? '';
    isLoadingMore = true;
    _requestedMore = true;
    _loadMoreError = null;
    notifyListeners();
    try {
      final loaded = await _service
          .fetchAccounts(
            user: user,
            category: selectedCategory,
            searchQuery: selectedSearchQuery,
            offset: accounts.length,
            limit: accountPageSize + 1,
          )
          .timeout(requestTimeout);
      if (!_isCurrent(generation) ||
          request != _listRequest ||
          category != selectedCategory) {
        return;
      }
      hasMore = loaded.length > accountPageSize;
      final known = accounts.map((row) => row.id).toSet();
      accounts = List.unmodifiable([
        ...accounts,
        ...loaded.take(accountPageSize).where((row) => known.add(row.id)),
      ]);
    } catch (error) {
      if (_isCurrent(generation) && request == _listRequest) {
        _loadMoreError = error;
      }
    } finally {
      if (_isCurrent(generation) && request == _listRequest) {
        isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  /*載入可連結的帳戶*/
  Future<List<ModelAccountingAccount>> loadLinkableAccounts(
    AccountCategory kind,
    String search,
    int offset,
    int limit,
  ) async {
    final generation = _accountGeneration;
    final owner = auth?.currentAccount ?? '';
    if (owner.isEmpty || !_isCurrent(generation)) {
      throw StateError('Account unavailable');
    }
    final rows = await _service
        .fetchAccounts(
          user: owner,
          category: kind.name,
          searchQuery: search,
          offset: offset,
          limit: limit,
        )
        .timeout(requestTimeout);
    if (!_isCurrent(generation)) throw StateError('Account scope changed');
    return rows;
  }

  bool Function() captureAccountBrowse() {
    final current = _browse.capture();
    final generation = _accountGeneration;
    final selected = (category, searchQuery);
    return () =>
        _isCurrent(generation) &&
        current() &&
        (category, searchQuery) == selected;
  }

  /*建立新的記帳帳戶*/
  Future<ModelAccountingAccount> createLinkedAccount(
    AccountCategory kind,
    String name, {
    required String currency,
    required String eventId,
  }) async {
    final generation = _accountGeneration;
    final owner = auth?.currentAccount ?? '';
    if (owner.isEmpty || !_isCurrent(generation)) {
      throw StateError('Account unavailable');
    }
    final created = await _service.createAccount(
      name: name,
      user: owner,
      currency: currency,
      category: kind.name,
      eventId: eventId,
    );
    if (!_isCurrent(generation)) throw StateError('Account scope changed');
    unawaited(loadAccounts(force: true));
    return created;
  }

  /*建立新的記帳帳戶*/
  Future<({ModelAccountingAccount account, EditorSaveResult feedback})>
  createAccount({
    required String name,
    AccountCategory? accountCategory,
    String? requestedCurrency,
    bool Function()? canRefresh,
  }) async {
    if (notifierDisposed) throw StateError('Controller disposed');
    final generation = _accountGeneration;
    final user = auth?.currentAccount ?? '';
    final selectedCategory = category;
    final browseCurrent = captureAccountBrowse();
    var currency = requestedCurrency ?? mainCurrency;
    if (currency == null || currency.isEmpty) {
      await loadMainCurrency();
      currency = mainCurrency ?? 'TWD';
    }
    if (!_isCurrent(generation)) {
      throw StateError('Account scope changed');
    }
    if (requestedCurrency == null) mainCurrency = currency;
    final destination = accountCategory?.name ?? selectedCategory;
    final modelAccountingAccount = await _service.createAccount(
      name: name,
      user: user,
      currency: currency,
      category: destination,
    );
    bool refreshCurrent() => browseCurrent() && canRefresh?.call() != false;
    return (
      account: modelAccountingAccount,
      feedback: _accountSaveFeedback(
        name: name,
        destination: ModelLedgerAccountCategory.normalize(destination),
        isCurrent: refreshCurrent,
      ),
    );
  }

  /*編輯記帳帳戶*/
  Future<EditorSaveResult> editAccount({
    required String accountId,
    required String name,
    required AccountCategory category,
  }) async {
    final generation = _accountGeneration;
    final scope = _scopeKey(auth);
    void assertCurrent() {
      if (!_isCurrent(generation) || scope != _scopeKey(auth)) {
        throw StateError('Account scope changed');
      }
    }

    assertCurrent();
    if (getAccountById(accountId) == null) {
      throw StateError('Ledger account unavailable');
    }
    await _identityRepository.update(
      scope: scope,
      points: false,
      accountId: accountId,
      name: name,
      category: category,
      assertCurrent: assertCurrent,
    );
    final refreshCurrent = captureAccountBrowse();
    return _accountSaveFeedback(
      name: name,
      destination: category,
      isCurrent: () => _isCurrent(generation) && refreshCurrent(),
      initialRead: () => _refreshAfterIdentityEdit(accountId, name, category),
    );
  }

  EditorSaveResult _accountSaveFeedback({
    required String name,
    required AccountCategory destination,
    required bool Function() isCurrent,
    Future<bool> Function()? initialRead,
  }) {
    final outside = !ModelLedgerAccountCategory.matchesIdentityFilter(
      name: name,
      category: destination,
      visibleCategory: ModelLedgerAccountCategory.normalize(category),
      search: searchQuery,
      cloud: _scopeKey(auth).storage?.name == 'cloud',
    );
    var firstRead = initialRead;
    return EditorSaveResult(
      outsideFilter: outside,
      issues: () async {
        final issue = await editorSaveReadIssue(
          isCurrent: isCurrent,
          read: () async {
            final read = firstRead;
            firstRead = null;
            if (read != null) return read();
            await loadAccounts(force: true, preserveWindow: true);
            return loadError == null;
          },
        );
        return [?issue];
      }(),
    );
  }

  Future<bool> _refreshAfterIdentityEdit(
    String id,
    String name,
    AccountCategory destination,
  ) async {
    final generation = _accountGeneration;
    final query = (category, searchQuery);
    if (_publishedQuery case final published?) {
      if (published == query) {
        final retained = _identityWindow;
        if (retained == null ||
            retained.query != query ||
            retained.rows < accounts.length) {
          _identityWindow = (query: query, rows: accounts.length);
        }
      }
      final matches = ModelLedgerAccountCategory.matchesIdentityFilter(
        name: name,
        category: destination,
        visibleCategory: ModelLedgerAccountCategory.normalize(published.$1),
        search: published.$2,
        cloud: _scopeKey(auth).storage?.name == 'cloud',
      );
      accounts = <ModelAccountingAccount>[
        for (final row in accounts)
          if (row.id != id)
            row
          else if (matches)
            row.copyWith(accountName: name.trim(), category: destination.name),
      ];
    }
    // Do not wait for a read that may still contain the previous identity.
    final loads = _loads = RefreshRequestCoordinator();
    _loadKey = query;
    await loadAccounts(force: true, preserveWindow: true);
    return !_isCurrent(generation) ||
        !identical(_loads, loads) ||
        query != (category, searchQuery) ||
        loadError == null;
  }

  /*刪除記帳帳戶*/
  Future<void> deleteAccount({required String accountId}) async {
    if (notifierDisposed) return;
    final generation = _accountGeneration;
    await _service.deleteAccount(accountId: accountId);
    if (_isCurrent(generation)) {
      await loadAccounts(force: true, deletedAccountId: accountId);
    }
  }

  /*更新記帳帳戶的圖片*/
  bool Function() captureAccountImageTarget(String accountId) {
    final browseCurrent = captureAccountBrowse();
    return () => browseCurrent() && getAccountById(accountId) != null;
  }

  Listenable get accountImageChanges => Listenable.merge([this, _browse]);

  Future<void> updateAccountImage(
    String accountId,
    XFile pickedFile, {
    bool Function()? isTargetCurrent,
  }) async {
    if (notifierDisposed) return;
    final generation = _accountGeneration;
    bool current() =>
        _isCurrent(generation) && isTargetCurrent?.call() != false;
    Uint8List bytes = await pickedFile.readAsBytes(); // Web / 手機都可以
    if (!current()) return;

    await _service.uploadAccountImageBytesDirect(
      accountId,
      bytes,
      isTargetCurrent: current,
    );

    if (!current()) return;
    _imageRevisions.update(
      accountId,
      (revision) => revision + 1,
      ifAbsent: () => 1,
    );
    notifyListeners();
  }

  /*依照帳戶 ID 取得記帳帳戶*/
  ModelAccountingAccount? getAccountById(String id) {
    return accounts.firstWhereOrNull((a) => a.id == id);
  }

  /*依照事件 ID 取得記帳帳戶*/
  Future<ModelAccountingAccount?> findAccountByEventId({
    required String eventId,
  }) async {
    return await _service.findAccountByEventId(
      eventId: eventId,
      user: auth?.currentAccount ?? '',
    );
  }

  /*更新記帳帳戶的餘額*/
  void updateAccountTotals({
    required String accountId,
    required int deltaBalance,
    required String? currency,
  }) {
    if (notifierDisposed || deltaBalance == 0) return;
    final index = accounts.indexWhere(
      (a) => a.id == accountId && (currency == null || a.currency == currency),
    );
    if (index == -1) return;

    final old = accounts[index];
    accounts[index] = old.copyWith(
      balance: old.balance + deltaBalance,
      currency: old.currency,
      exchangeRate: old.exchangeRate,
    );

    notifyListeners();
  }

  Future<void> refreshAfterMainCurrencyChange(
    String accountId, {
    required bool Function() isCurrent,
    Future<void> Function(String)? refreshSummary,
  }) async {
    if (!isCurrent()) return;
    final generation = _accountGeneration;
    await refreshAccount(accountId, onlyThisAccount: true);
    if (_isCurrent(generation) && isCurrent()) {
      await refreshSummary?.call(accountId);
    }
  }

  /*更改記帳帳戶的主要幣別*/
  Future<bool> changeMainCurrency({
    required String accountId,
    required String currency,
  }) async {
    if (notifierDisposed) return false;
    final generation = _accountGeneration;
    await _service.switchMainCurrency(accountId: accountId, currency: currency);
    return _isCurrent(generation);
  }
}
