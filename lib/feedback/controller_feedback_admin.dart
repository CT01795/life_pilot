import 'dart:async';
import 'dart:typed_data';
import 'package:life_pilot/feedback/model_feedback_thumbnail.dart';
import 'package:life_pilot/feedback/model_feedback_page.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/feedback/model_feedback.dart';
import 'package:life_pilot/feedback/model_feedback_list.dart';
import 'package:life_pilot/feedback/service_feedback.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerFeedbackAdmin extends SafeChangeNotifier {
  final ServiceFeedback _service;
  final ControllerAuth auth;

  ControllerFeedbackAdmin(
    ServiceFeedback service,
    this.auth, {
    this.requestTimeout = const Duration(seconds: 30),
    FeedbackPageLoader? pageLoader,
  }) : _service = service,
       _pageLoader = pageLoader ?? service.loadFeedbackPage,
       _freshPageLoader =
           pageLoader ??
           (({required statuses, before}) => service.loadFeedbackPage(
             statuses: statuses,
             before: before,
             fresh: true,
           )) {
    _account = auth.currentAccount;
    auth.addListener(_onAccountChanged);
  }
  String? _account;
  final Duration requestTimeout;
  final FeedbackPageLoader _pageLoader;
  final FeedbackPageLoader _freshPageLoader;
  FeedbackCursor? _cursor;
  int _revision = 0;
  final Set<int> _updating = {};
  Completer<void>? _queuedRefresh;
  final _contentLoads = <int, Future<void>>{};
  final _attachmentReads = <(int, String), Future<Uint8List>>{};

  Future<Uint8List?> readScreenshot(
    ModelFeedback feedback,
    int index, {
    required bool preview,
  }) {
    if (!canReadScreenshots(feedback)) {
      return Future.error(StateError('Feedback request changed'));
    }
    final paths = feedback.screenshotPaths;
    if (paths == null || index < 0 || index >= paths.length) {
      return Future.value();
    }
    final path = preview
        ? ModelFeedbackThumbnail.pathFor(paths[index])
        : paths[index];
    if (path == null) return Future.value();
    final key = (feedback.id, path);
    final cached = _attachmentReads.remove(key);
    if (cached != null) {
      _attachmentReads[key] = cached;
      return cached;
    }
    final revision = _revision;
    late Future<Uint8List> request;
    request =
        Future<Uint8List>.sync(() async {
          final bytes = await _service
              .downloadScreenshot(path)
              .timeout(requestTimeout);
          if (!_active(revision) || !canReadScreenshots(feedback)) {
            throw StateError('Feedback request changed');
          }
          return bytes;
        }).catchError((Object error, StackTrace stack) {
          if (identical(_attachmentReads[key], request)) {
            _attachmentReads.remove(key);
          }
          Error.throwWithStackTrace(error, stack);
        });
    _attachmentReads[key] = request;
    if (_attachmentReads.length > 12) {
      _attachmentReads.remove(_attachmentReads.keys.first);
    }
    return request;
  }

  Future<void> loadContent(ModelFeedback feedback) =>
      _loadDetailIfNeeded(feedback, needed: !feedback.contentLoaded);

  Future<void> loadScreenshotPaths(ModelFeedback feedback) =>
      _loadDetailIfNeeded(feedback, needed: feedback.screenshotPaths == null);

  Future<void> _loadDetailIfNeeded(
    ModelFeedback feedback, {
    required bool needed,
  }) {
    if (!canReadScreenshots(feedback)) {
      return Future.error(StateError('Feedback request changed'));
    }
    if (!needed) return Future.value();
    final active = _contentLoads[feedback.id];
    if (active != null) return active;
    final revision = _revision;
    late Future<void> request;
    request =
        Future<void>.sync(() async {
          final detail = await _service
              .loadDetail(feedback.id)
              .timeout(requestTimeout);
          if (!_active(revision) || !canReadScreenshots(feedback)) {
            throw StateError('Feedback request changed');
          }
          feedback.content = detail.content;
          feedback.screenshotPaths = detail.screenshotPaths;
          feedback.contentLoaded = true;
        }).whenComplete(() {
          if (identical(_contentLoads[feedback.id], request)) {
            _contentLoads.remove(feedback.id);
          }
        });
    _contentLoads[feedback.id] = request;
    return request;
  }

  /// A retained dialog must not load a row from a previous account or list.
  bool canReadScreenshots(ModelFeedback feedback) =>
      _active(_revision) &&
      _feedbackList.any((row) => identical(row, feedback));

  List<ModelFeedback>? _visibleCache;

  bool _active(int revision) =>
      !notifierDisposed &&
      revision == _revision &&
      _account == auth.currentAccount;

  void _onAccountChanged() {
    if (_account == auth.currentAccount) return;
    _account = auth.currentAccount;
    _revision++;
    _cancelQueuedRefresh();
    _feedbackList = const [];
    _visibleCache = null;
    _cursor = null;
    _updating.clear();
    _attachmentReads.clear();
    _contentLoads.clear();
    isLoading = false;
    isLoadingMore = false;
    hasMore = false;
    loadError = null;
    loadMoreError = null;
    _selectedStatuses
      ..clear()
      ..addAll({'pending', 'in_progress'});
    _selectedStatusesCache = null;
    notifyListeners();
  }

  @override
  void dispose() {
    auth.removeListener(_onAccountChanged);
    _cancelQueuedRefresh();
    super.dispose();
  }

  List<ModelFeedback> _feedbackList = const [];
  List<ModelFeedback> get feedbackList => _feedbackList;
  bool isLoading = false;
  Object? loadError;
  Object? loadMoreError;
  bool isLoadingMore = false;
  bool hasMore = false;
  final Set<String> _selectedStatuses = {'pending', 'in_progress'};
  Set<String>? _selectedStatusesCache;
  Set<String> get selectedStatuses =>
      _selectedStatusesCache ??= Set.unmodifiable(_selectedStatuses);

  Future<void> loadFeedback() async {
    if (notifierDisposed || isLoading || _updating.isNotEmpty) return;
    return _loadPaged(replace: true);
  }

  Future<void> refresh() {
    if (notifierDisposed) return Future.value();
    final queued = _queuedRefresh ??= Completer<void>();
    _runQueuedRefresh();
    return queued.future;
  }

  void _cancelQueuedRefresh() {
    final queued = _queuedRefresh;
    _queuedRefresh = null;
    queued?.complete();
  }

  void _runQueuedRefresh() {
    final queued = _queuedRefresh;
    if (queued == null ||
        notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        _updating.isNotEmpty) {
      return;
    }
    _queuedRefresh = null;
    queued.complete(_loadPaged(replace: true, fresh: true));
  }

  List<ModelFeedback> get visibleFeedback =>
      _visibleCache ??= List.unmodifiable(
        feedbackList.where(
          (feedback) => _selectedStatuses.contains(feedback.status),
        ),
      );

  void toggleStatus(String status) {
    if (notifierDisposed) return;
    if (_updating.isNotEmpty) return;
    _selectedStatuses.contains(status)
        ? _selectedStatuses.remove(status)
        : _selectedStatuses.add(status);
    _selectedStatusesCache = null;
    _visibleCache = null;
    notifyListeners();
    unawaited(_loadPaged(replace: true, fresh: true));
  }

  Future<void> loadMore() => _loadPaged(replace: false);

  bool isUpdating(int id) => _updating.contains(id);

  Future<void> _loadPaged({required bool replace, bool fresh = false}) async {
    if (notifierDisposed ||
        _updating.isNotEmpty ||
        (!replace && (isLoading || isLoadingMore || !hasMore))) {
      return;
    }
    final revision = replace ? ++_revision : _revision;
    final statuses = Set<String>.of(_selectedStatuses);
    if (replace) {
      _cursor = null;
      hasMore = false;
      _attachmentReads.clear();
      isLoadingMore = false;
      loadError = null;
      loadMoreError = null;
    }
    if (statuses.isEmpty) {
      _feedbackList = const [];
      _visibleCache = null;
      hasMore = false;
      isLoading = false;
      notifyListeners();
      _runQueuedRefresh();
      return;
    }
    if (replace) {
      isLoading = true;
    } else {
      isLoadingMore = true;
      loadMoreError = null;
    }
    notifyListeners();
    try {
      final loader = fresh ? _freshPageLoader : _pageLoader;
      final page = await loader(
        statuses: statuses,
        before: replace ? null : _cursor,
      ).timeout(requestTimeout);
      if (!_active(revision) || _queuedRefresh != null) return;
      if (page.hasMore && page.cursor == null) {
        throw const FormatException('Missing feedback cursor');
      }
      _feedbackList = replace ? page.rows : [..._feedbackList, ...page.rows];
      _sortAndDeduplicate();
      _cursor = page.cursor;
      hasMore = page.hasMore;
    } catch (error) {
      if (_active(revision) && _queuedRefresh == null) {
        if (replace) {
          loadError = error;
        } else {
          loadMoreError = error;
        }
      }
    } finally {
      if (_active(revision)) {
        isLoading = false;
        isLoadingMore = false;
        notifyListeners();
        _runQueuedRefresh();
      }
    }
  }

  /// Null means ignored/stale; false means persistence failed.
  Future<bool?> updateStatus(
    ModelFeedback feedback,
    String status,
    String adminAccount,
  ) async {
    if (notifierDisposed ||
        isLoading ||
        isLoadingMore ||
        _updating.contains(feedback.id)) {
      return null;
    }
    if (!_feedbackList.any((item) => identical(item, feedback))) return null;
    if (feedback.status == status) return true;
    final revision = _revision;
    _updating.add(feedback.id);
    notifyListeners();
    try {
      if (!_active(revision)) return null;
      final update = feedback.withStatus(status, adminAccount, DateTime.now());
      await _service.updateFeedback(feedback: update);
      if (!_active(revision)) return null;
      // Preserve loaded screenshot paths on the displayed model.
      feedback.status = update.status;
      feedback.isOk = update.isOk;
      feedback.dealBy = update.dealBy;
      feedback.dealAt = update.dealAt;
      _sortAndDeduplicate();
      return true;
    } catch (_) {
      return _active(revision) ? false : null;
    } finally {
      if (_active(revision)) {
        _updating.remove(feedback.id);
        notifyListeners();
        _runQueuedRefresh();
      }
    }
  }

  void _sortAndDeduplicate() {
    _visibleCache = null;
    _feedbackList = ModelFeedbackList.ordered(feedbackList);
  }
}
