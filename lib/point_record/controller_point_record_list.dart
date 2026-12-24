import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/accounting/controller_ledger_overview_opening.dart';
import 'package:life_pilot/accounting/controller_ledger_account_browse.dart';
import 'package:life_pilot/subscription/model_personal_date_cleanup.dart';
import 'package:life_pilot/record_statistics/controller_ledger_pagination.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/accounting/repository_ledger_account_identity.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';
import 'package:life_pilot/utils/refresh_request_coordinator.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/model_personal_data_scope.dart';
import 'package:life_pilot/accounting/controller_ledger_account_images.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/const.dart' show TableNames;

class ControllerPointRecordList extends SafeChangeNotifier {
  final overviewOpening = ControllerLedgerOverviewOpening();
  final _imageRevisions = <String, int>{};

  int imageRevision(String accountId) => _imageRevisions[accountId] ?? 0;

  LedgerAccountImages accountImages(String id, bool Function() isCurrent) =>
      ownedLedgerAccountImages(
        auth: auth,
        table: TableNames.pointRecordAccount,
        accountId: id,
        revision: imageRevision(id),
        isCurrent: isCurrent,
        save: (picked, current) =>
            updateAccountImage(id, picked, isTargetCurrent: current),
      );

  static const accountPageSize = 20;
  final ServicePointRecord service;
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
  final _accountRefreshes = <String, Object>{};

  String? _currentCategory;
  String get category => _currentCategory == null
      ? AccountCategory.personal.name
      : _currentCategory!;

  Future<void> setCategory(String category) async {
    if (notifierDisposed || _currentCategory == category) return;
    if (this.category != category) _browse.changed();
    _currentCategory = category;
    accounts = [];

    await loadAccounts();
  }

  ControllerPointRecordList({
    required this.service,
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
            auth?.personalDataRevisionFor(PersonalCleanupModule.points) ?? 0,
      );

  List<ModelPointRecordAccount> accounts = [];
  String searchQuery = '';

  void updateSearchQueryDebounced(String value) {
    _browse.changed();
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 280),
      () => applySearchQuery(value),
    );
  }

  Future<void> applySearchQuery(String value) async {
    _searchDebounce?.cancel();
    _searchDebounce = null;
    final normalized = value.trim();
    if (normalized == searchQuery) return;
    _browse.changed();
    searchQuery = normalized;
    await loadAccounts();
  }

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

  bool _isCurrent(int generation) =>
      !notifierDisposed &&
      generation == _accountGeneration &&
      _dataScopeKey == _scopeKey(auth);

  /// After a detail write, reload only the account already in this list.
  Future<void> refreshAccount(String accountId) async {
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
      final updated = await service
          .fetchAccountById(user: user, accountId: accountId)
          .timeout(requestTimeout);
      if (!current() || request != _listRequest) return;
      if (updated == null) {
        return;
      }
      accounts = [
        for (final row in accounts)
          if (row.id == accountId) updated else row,
      ];
      notifyListeners();
    } catch (_) {
      // Keep the current search window if this account cannot be refreshed.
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
          await readLedgerAccountRefreshWindow<ModelPointRecordAccount>(
            pageSize: accountPageSize,
            keepRows: keepRows,
            isCurrent: current,
            read: (offset, limit) => service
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
    } catch (error) {
      if (_isCurrent(generation) && request == _listRequest) loadError = error;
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
        sameOwnerAndStorage && (_publishedQuery != null || isLoading);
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
    loadError = null;
    _currentCategory = null;
    if (notify) notifyListeners();
  }

  Future<List<ModelPointRecordAccount>> loadLinkableAccounts(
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
    final rows = await service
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

  Future<ModelPointRecordAccount> createLinkedAccount(
    AccountCategory kind,
    String name, {
    required String eventId,
  }) async {
    final generation = _accountGeneration;
    final owner = auth?.currentAccount ?? '';
    if (owner.isEmpty || !_isCurrent(generation)) {
      throw StateError('Account unavailable');
    }
    const String? currency = null;
    final created = await service.createAccount(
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

  bool Function() captureAccountBrowse() {
    final current = _browse.capture();
    final generation = _accountGeneration;
    final selected = (category, searchQuery);
    return () =>
        _isCurrent(generation) &&
        current() &&
        (category, searchQuery) == selected;
  }

  Future<({ModelPointRecordAccount account, EditorSaveResult feedback})>
  createAccount({
    required String name,
    AccountCategory? accountCategory,
    bool Function()? canRefresh,
  }) async {
    if (notifierDisposed) throw StateError('Controller disposed');
    final selectedCategory = category;
    final browseCurrent = captureAccountBrowse();
    final destination = accountCategory?.name ?? selectedCategory;
    final modelPointRecordAccount = await service.createAccount(
      name: name,
      user: auth?.currentAccount ?? '',
      currency: null,
      category: destination,
    );
    bool refreshCurrent() => browseCurrent() && canRefresh?.call() != false;
    return (
      account: modelPointRecordAccount,
      feedback: _accountSaveFeedback(
        name: name,
        destination: ModelLedgerAccountCategory.normalize(destination),
        isCurrent: refreshCurrent,
      ),
    );
  }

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
      points: true,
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
      accounts = <ModelPointRecordAccount>[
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

  Future<void> deleteAccount({required String accountId}) async {
    if (notifierDisposed) return;
    final generation = _accountGeneration;
    await service.deleteAccount(accountId: accountId);
    if (_isCurrent(generation)) {
      await loadAccounts(force: true, deletedAccountId: accountId);
    }
  }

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
      final loaded = await service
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

    await service.uploadAccountImageBytesDirect(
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

  ModelPointRecordAccount? getAccountById(String id) {
    return accounts.firstWhereOrNull((a) => a.id == id);
  }

  Future<ModelPointRecordAccount?> findAccountByEventId({
    required String eventId,
  }) async {
    return await service.findAccountByEventId(
      eventId: eventId,
      user: auth?.currentAccount ?? '',
    );
  }

  void updateAccountTotals({
    required String accountId,
    required int deltaPoints,
  }) {
    if (notifierDisposed || deltaPoints == 0) return;
    final index = accounts.indexWhere((a) => a.id == accountId);
    if (index == -1) return;

    final old = accounts[index];
    accounts[index] = old.copyWith(points: old.points + deltaPoints);

    notifyListeners();
  }
}
