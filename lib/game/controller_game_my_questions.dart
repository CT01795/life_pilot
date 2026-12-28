import 'dart:async';

import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart' show ServiceGame;
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef _QuestionQuery = ({
  String keyword,
  String? group,
  QuestionStatusFilter status,
});

typedef _QuestionRead = ({
  MyGameQuestionPage page,
  List<String> groups,
  _QuestionQuery query,
});

/// Owns question-list state and operations; navigation and messages stay in View.
class ControllerGameMyQuestions extends SafeChangeNotifier {
  ControllerGameMyQuestions({
    required this._service,
    required this.gameName,
    this.requestTimeout = const Duration(seconds: 30),
  });

  final ServiceGame _service;
  final String gameName;
  final Duration requestTimeout;
  List<MyGameQuestion> _questions = const [];
  List<String> _groups = const [];
  int _totalCount = 0;
  bool? _pageHasMore;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasLoaded = false;
  bool _hasError = false;
  bool _appendFailed = false;
  bool _refreshFailed = false;
  int? _keepRows;
  bool _editorRefresh = false;
  int _filterRevision = 0;
  bool _hasGroupCache = false;
  bool _groupsDirty = false;
  int _groupRevision = 0;
  int _loadGeneration = 0;
  final Set<String> _deletingIds = {};
  final Set<String> _updatingIds = {};
  String _appliedKeyword = '';
  String? _selectedGroup;
  QuestionStatusFilter _statusFilter = QuestionStatusFilter.all;
  _QuestionQuery? _loadingQuery;
  _QuestionQuery? _loadedQuery;
  _QuestionQuery get _query =>
      (keyword: _appliedKeyword, group: _selectedGroup, status: _statusFilter);

  List<MyGameQuestion> get questions => _questions;
  List<String> get groups => _groups;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get hasCurrentResults => _loadedQuery == _query;
  bool get hasError => _hasError;
  bool get _hasMore => _pageHasMore ?? _questions.length < _totalCount;
  bool get refreshFailed => _refreshFailed;
  QuestionPageFooter get paging {
    final visible = _loadedQuery == _query && !_isLoading && !refreshFailed;
    return (
      hasMore: visible && _hasMore,
      loading: visible && _isLoadingMore,
      failed: visible && _appendFailed,
    );
  }

  String get appliedKeyword => _appliedKeyword;
  String? get selectedGroup => _selectedGroup;
  QuestionStatusFilter get statusFilter => _statusFilter;
  bool isBusy(String id) =>
      _deletingIds.contains(id) || _updatingIds.contains(id);

  void applySearch(String keyword) {
    if (notifierDisposed) return;
    final next = keyword.trim();
    if (_appliedKeyword == next) return;
    _appliedKeyword = next;
    _filterChanged();
    notifyListeners();
  }

  void selectGroup(String? group) {
    if (notifierDisposed) return;
    if (_selectedGroup == group) return;
    _selectedGroup = group;
    _filterChanged();
    notifyListeners();
  }

  void selectStatus(QuestionStatusFilter status) {
    if (notifierDisposed) return;
    if (_statusFilter == status) return;
    _statusFilter = status;
    _filterChanged();
    notifyListeners();
  }

  void _filterChanged() {
    _filterRevision++;
    _loadingQuery = null;
    _isLoadingMore = false;
    _appendFailed = false;
    _refreshFailed = false;
    _keepRows = null;
    _editorRefresh = false;
  }

  /// Refresh the loaded range in the existing management request.
  Future<bool?> refreshAfterEditor() {
    if (notifierDisposed) return Future.value(null);
    _editorRefresh = true;
    _keepRows = hasCurrentResults ? _questions.length : 0;
    _groupsDirty = true;
    _groupRevision++;
    return load(refreshGroups: true);
  }

  /// Null means the request was superseded or the controller was disposed.
  Future<bool?> load({bool append = false, bool refreshGroups = false}) async {
    if (notifierDisposed) return null;
    final query = _query;
    // Ordinary duplicate reads are ignored, but a requested classification
    // refresh must supersede the old response (for example after an edit).
    if (!append && _isLoading && _loadingQuery == query && !refreshGroups) {
      return true;
    }
    if (append &&
        (_isLoading ||
            _isLoadingMore ||
            refreshFailed ||
            !_hasMore ||
            _loadedQuery != query)) {
      return true;
    }
    final fetchGroups =
        !append && (refreshGroups || !_hasGroupCache || _groupsDirty);
    final groupRevision = _groupRevision;
    final filterRevision = _filterRevision;
    final generation = ++_loadGeneration;
    final offset = append ? _questions.length : 0;
    final editorRefresh = !append && _editorRefresh;
    final limit = editorRefresh ? (_keepRows ?? 0).clamp(20, 100) : 20;
    _appendFailed = false;
    if (append) {
      _isLoadingMore = true;
    } else {
      _loadingQuery = query;
      _isLoadingMore = false;
      _isLoading = true;
      _hasError = false;
      _refreshFailed = false;
    }
    notifyListeners();
    var reading = true;
    bool isCurrent() =>
        reading &&
        !notifierDisposed &&
        generation == _loadGeneration &&
        filterRevision == _filterRevision;
    try {
      if (!isCurrent()) return null;
      final result = await _readPage(
        query: query,
        offset: offset,
        limit: limit,
        append: append,
        fetchGroups: fetchGroups,
        isCurrent: isCurrent,
      ).timeout(requestTimeout);
      if (!isCurrent() || result == null) return null;
      final (:page, :groups, query: effectiveQuery) = result;
      final first = (
        questions: page.questions,
        totalCount: page.totalCount,
        hasMore: page.hasMore,
      );
      final keepRows = _keepRows ?? 0;
      final window =
          !append &&
              !editorRefresh &&
              effectiveQuery == query &&
              keepRows > page.questions.length
          ? await readQuestionWindow(
              first: first,
              keepRows: keepRows,
              isCurrent: isCurrent,
              read: (offset) async {
                final next = await _service
                    .fetchMyQuestions(
                      gameName: gameName,
                      keyword: query.keyword,
                      group: query.group,
                      status: query.status.name,
                      offset: offset,
                    )
                    .timeout(requestTimeout);
                return (
                  questions: next.questions,
                  totalCount: next.totalCount,
                  hasMore: next.hasMore,
                );
              },
            )
          : first;
      if (!isCurrent() || window == null) return null;
      _questions = List.unmodifiable(
        append ? _questions.followedBy(window.questions) : window.questions,
      );
      _totalCount = window.totalCount;
      _pageHasMore = window.hasMore;
      if (!append) {
        _keepRows = null;
        _editorRefresh = false;
      }
      if (!identical(groups, _groups)) _groups = List.unmodifiable(groups);
      if (fetchGroups) {
        _hasGroupCache = true;
        _groupsDirty = groupRevision != _groupRevision;
      }
      _hasLoaded = true;
      _loadedQuery = effectiveQuery;
      return true;
    } catch (error, stackTrace) {
      if (!isCurrent()) return null;
      logger.e(
        append
            ? 'Load more game questions failed'
            : 'Load game questions failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (append) {
        _appendFailed = true;
      } else if (!hasCurrentResults) {
        _hasError = true;
      } else {
        _refreshFailed = true;
      }
      return false;
    } finally {
      // Timing out does not cancel HTTP. Prevent a late response from starting
      // a fallback query or publishing into a completed/replaced read.
      reading = false;
      if (!notifierDisposed && generation == _loadGeneration) {
        if (!append) _loadingQuery = null;
        _isLoading = false;
        _isLoadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<_QuestionRead?> _readPage({
    required _QuestionQuery query,
    required int offset,
    required int limit,
    required bool append,
    required bool fetchGroups,
    required bool Function() isCurrent,
  }) async {
    late MyGameQuestionPage page;
    late List<String> groups;
    if (fetchGroups) {
      final result = await _service.fetchMyQuestionManagementPage(
        gameName: gameName,
        keyword: query.keyword,
        group: query.group,
        status: query.status.name,
        offset: offset,
        limit: limit,
      );
      page = result.page;
      groups = result.groups;
    } else {
      page = await _service.fetchMyQuestions(
        gameName: gameName,
        keyword: query.keyword,
        group: query.group,
        status: query.status.name,
        offset: offset,
        limit: limit,
      );
      groups = _groups;
    }
    if (!isCurrent()) return null;
    var effectiveQuery = query;
    if (!append && query.group != null && !groups.contains(query.group)) {
      // A committed write may remove the group's last question. Keep the
      // selected filter until the user clears it instead of jumping to all.
      if (_keepRows != null) {
        return (page: page, groups: [...groups, query.group!], query: query);
      }
      if (_query == query) _selectedGroup = null;
      effectiveQuery = (
        keyword: query.keyword,
        group: null,
        status: query.status,
      );
      page = await _service.fetchMyQuestions(
        gameName: gameName,
        keyword: query.keyword,
        status: query.status.name,
      );
      if (!isCurrent()) return null;
    }
    return (page: page, groups: groups, query: effectiveQuery);
  }

  Future<bool> deleteQuestion(String id) async {
    if (notifierDisposed || isBusy(id)) return false;
    final wasVisible = _questions.any((question) => question.id == id);
    _deletingIds.add(id);
    notifyListeners();
    try {
      if (notifierDisposed) return false;
      await _service.deleteMyQuestion(gameName: gameName, questionId: id);
      if (!notifierDisposed) {
        _groupsDirty = true;
        _groupRevision++;
        if (wasVisible || _questions.any((question) => question.id == id)) {
          _reconcileQuestionChange(id);
        }
      }
      return !notifierDisposed;
    } finally {
      _deletingIds.remove(id);
      notifyListeners();
    }
  }

  Future<bool> setQuestionActive(String id, bool active) async {
    if (notifierDisposed || isBusy(id)) return false;
    final wasVisible = _questions.any((question) => question.id == id);
    _updatingIds.add(id);
    notifyListeners();
    try {
      if (notifierDisposed) return false;
      await _service.setMyQuestionActive(
        gameName: gameName,
        questionId: id,
        isActive: active,
      );
      if (!notifierDisposed) {
        _groupsDirty = true;
        _groupRevision++;
        if (wasVisible || _questions.any((question) => question.id == id)) {
          _reconcileQuestionChange(id, active: active);
        }
      }
      return !notifierDisposed;
    } finally {
      _updatingIds.remove(id);
      notifyListeners();
    }
  }

  void _reconcileQuestionChange(String id, {bool? active}) {
    _editorRefresh = false;
    final loaded = _loadedQuery;
    _keepRows ??= 0;
    if (loaded != null) {
      if (loaded == _query && _keepRows! < _questions.length) {
        _keepRows = _questions.length;
      }
      final visible = active != null && loaded.status.includes(active);
      if (!visible && _questions.any((question) => question.id == id)) {
        if (_totalCount > 0) _totalCount--;
      }
      _questions = List.unmodifiable([
        for (final question in _questions)
          if (question.id != id)
            question
          else if (visible)
            question.withActive(active),
      ]);
    }
    unawaited(load(refreshGroups: true));
  }
}
