import 'dart:async';

import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart' show ServiceGame;
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

typedef _SocialQuestionQuery = ({
  String keyword,
  String? category,
  QuestionStatusFilter status,
});

/// Social question state and operations; navigation and messages remain in View.
class ControllerGameSocialQuestions extends SafeChangeNotifier {
  ControllerGameSocialQuestions({
    required this._service,
    this.requestTimeout = const Duration(seconds: 30),
  });

  final ServiceGame _service;
  final Duration requestTimeout;
  List<MySocialQuestion> _questions = const [];
  List<String> _categories = const [];
  final Set<String> _busyIds = {};
  String _keyword = '';
  String? _category;
  QuestionStatusFilter _status = QuestionStatusFilter.all;
  int _totalCount = 0;
  bool? _pageHasMore;
  bool _loading = true;
  bool _loadingMore = false;
  bool _loaded = false;
  bool _loadError = false;
  bool _appendFailed = false;
  bool _refreshFailed = false;
  int? _keepRows;
  bool _editorRefresh = false;
  int _filterRevision = 0;
  bool _hasCategoryCache = false;
  bool _categoriesDirty = false;
  int _categoryRevision = 0;
  int _generation = 0;
  _SocialQuestionQuery? _loadingQuery, _loadedQuery;
  _SocialQuestionQuery get _query =>
      (keyword: _keyword, category: _category, status: _status);

  List<MySocialQuestion> get questions => _questions;
  List<String> get categories => _categories;
  int get totalCount => _totalCount;
  bool get isLoading => _loading;
  bool get hasLoaded => _loaded;
  bool get hasCurrentResults => _loadedQuery == _query;
  bool get hasError => _loadError;
  bool get _hasMore => _pageHasMore ?? _questions.length < _totalCount;
  bool get refreshFailed => _refreshFailed;
  QuestionPageFooter get paging {
    final visible = _loadedQuery == _query && !_loading && !refreshFailed;
    return (
      hasMore: visible && _hasMore,
      loading: visible && _loadingMore,
      failed: visible && _appendFailed,
    );
  }

  String get appliedKeyword => _keyword;
  String? get selectedCategory => _category;
  QuestionStatusFilter get status => _status;
  bool isBusy(String id) => _busyIds.contains(id);

  void applySearch(String keyword) {
    final next = keyword.trim();
    if (notifierDisposed || _keyword == next) return;
    _keyword = next;
    _filterChanged();
  }

  void selectCategory(String? category) {
    if (notifierDisposed || _category == category) return;
    _category = category;
    _filterChanged();
  }

  void selectStatus(QuestionStatusFilter status) {
    if (notifierDisposed || _status == status) return;
    _status = status;
    _filterChanged();
  }

  void _filterChanged() {
    _filterRevision++;
    _loadingQuery = null;
    _loadingMore = false;
    _appendFailed = false;
    _refreshFailed = false;
    _keepRows = null;
    _editorRefresh = false;
  }

  Future<bool?> refreshAfterEditor() {
    if (notifierDisposed) return Future.value(null);
    _editorRefresh = true;
    _keepRows = hasCurrentResults ? _questions.length : 0;
    invalidateCategories();
    return load(refreshCategories: true);
  }

  void invalidateCategories() {
    if (notifierDisposed) return;
    _categoriesDirty = true;
    _categoryRevision++;
  }

  /// Null denotes a stale/disposed request or an ignored duplicate read.
  Future<bool?> load({
    bool append = false,
    bool refreshCategories = false,
  }) async {
    if (notifierDisposed) return null;
    final query = _query;
    if (!append && _loading && _loadingQuery == query && !refreshCategories) {
      return null;
    }
    if (append &&
        (_loading ||
            _loadingMore ||
            refreshFailed ||
            !_hasMore ||
            _loadedQuery != query)) {
      return null;
    }
    final generation = ++_generation;
    final filterRevision = _filterRevision;
    bool isCurrent() =>
        !notifierDisposed &&
        generation == _generation &&
        filterRevision == _filterRevision;
    final offset = append ? _questions.length : 0;
    final editorRefresh = !append && _editorRefresh;
    final limit = editorRefresh ? (_keepRows ?? 0).clamp(20, 50) : 20;
    final revision = _categoryRevision;
    final fetchCategories =
        !append &&
        (refreshCategories || !_hasCategoryCache || _categoriesDirty);
    _appendFailed = false;
    if (append) {
      _loadingMore = true;
    } else {
      _loadingQuery = query;
      _loadingMore = false;
      _loading = true;
      _loadError = false;
      _refreshFailed = false;
    }
    notifyListeners();
    try {
      if (!isCurrent()) return null;
      final results =
          await (fetchCategories
                  ? _service.fetchMySocialQuestionManagementPage(
                      keyword: query.keyword,
                      category: query.category,
                      status: query.status.name,
                      limit: limit,
                    )
                  : _service
                        .fetchMySocialQuestions(
                          keyword: query.keyword,
                          category: query.category,
                          status: query.status.name,
                          offset: offset,
                          limit: limit,
                        )
                        .then((page) => (page: page, categories: _categories)))
              .timeout(requestTimeout);
      if (!isCurrent()) return null;
      final page = results.page;
      ({List<MySocialQuestion> questions, int totalCount, bool? hasMore})
      snapshot(MySocialQuestionPage page) => (
        questions: page.questions,
        totalCount: page.totalCount,
        hasMore: page.hasMore,
      );
      final keepRows = _keepRows ?? 0;
      final window =
          !append && !editorRefresh && keepRows > page.questions.length
          ? await readQuestionWindow(
              first: snapshot(page),
              keepRows: keepRows,
              isCurrent: isCurrent,
              read: (offset) async => snapshot(
                await _service
                    .fetchMySocialQuestions(
                      keyword: query.keyword,
                      category: query.category,
                      status: query.status.name,
                      offset: offset,
                    )
                    .timeout(requestTimeout),
              ),
            )
          : snapshot(page);
      if (!isCurrent() || window == null) return null;
      _questions = List.unmodifiable(
        append ? _questions.followedBy(window.questions) : window.questions,
      );
      _totalCount = window.totalCount;
      _pageHasMore = window.hasMore;
      final categories =
          !append &&
              _keepRows != null &&
              query.category != null &&
              !results.categories.contains(query.category)
          ? [...results.categories, query.category!]
          : results.categories;
      if (!append) {
        _keepRows = null;
        _editorRefresh = false;
      }
      if (!identical(categories, _categories)) {
        _categories = List.unmodifiable(categories);
      }
      if (fetchCategories) {
        _hasCategoryCache = true;
        _categoriesDirty = revision != _categoryRevision;
      }
      _loaded = true;
      _loadedQuery = query;
      return true;
    } catch (error, stackTrace) {
      if (!isCurrent()) return null;
      logger.e(
        'Load Social questions failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (append) {
        _appendFailed = true;
      } else if (!hasCurrentResults) {
        _loadError = true;
      } else {
        _refreshFailed = true;
      }
      return false;
    } finally {
      if (!notifierDisposed && generation == _generation) {
        if (!append) _loadingQuery = null;
        _loading = false;
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  Future<bool> deleteQuestion(String id) =>
      _write(id, () => _service.deleteMySocialQuestion(id));

  Future<bool> setQuestionActive(String id, bool active) => _write(
    id,
    () => _service.setMySocialQuestionActive(id: id, isActive: active),
    active: active,
  );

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
    unawaited(load(refreshCategories: true));
  }

  Future<bool> _write(
    String id,
    Future<void> Function() action, {
    bool? active,
  }) async {
    if (notifierDisposed || !_busyIds.add(id)) return false;
    final wasVisible = _questions.any((question) => question.id == id);
    notifyListeners();
    try {
      if (notifierDisposed) return false;
      await action();
      if (notifierDisposed) return false;
      invalidateCategories();
      if (wasVisible || _questions.any((question) => question.id == id)) {
        _reconcileQuestionChange(id, active: active);
      }
      return true;
    } finally {
      _busyIds.remove(id);
      notifyListeners();
    }
  }
}
