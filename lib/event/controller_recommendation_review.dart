import 'package:life_pilot/event/model_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_review.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

class ControllerRecommendationReview extends SafeChangeNotifier {
  ControllerRecommendationReview(this._repository, this._isCurrent);

  final RepositoryRecommendationReview _repository;
  final bool Function() _isCurrent;
  List<RecommendationReport> _rows = const [];
  RecommendationReport? _cursor;
  bool _loaded = false, _hasMore = false, _loading = false, _working = false;
  bool _loadFailed = false, _appendFailed = false;

  bool get _current => !notifierDisposed && _isCurrent();
  List<RecommendationReport> get rows => _current ? _rows : const [];
  bool get loaded => _loaded;
  bool get hasMore => _hasMore;
  bool get loading => _loading;
  bool get working => _working;
  bool get loadFailed => _loadFailed;
  bool get appendFailed => _appendFailed;

  Future<void> load({bool more = false}) async {
    if (!_current || _loading || _working || (more && !_hasMore)) return;
    _loading = true;
    if (more) {
      _appendFailed = false;
    } else {
      _loadFailed = false;
    }
    notifyListeners();
    try {
      final page = await _repository.readPage(more ? _cursor : null);
      if (!_current) return;
      final unique = {
        if (more)
          for (final row in _rows) row.id: row,
        for (final row in page.rows) row.id: row,
      };
      _rows = List.unmodifiable(unique.values);
      if (page.rows.isNotEmpty) {
        _cursor = page.rows.last;
      } else if (!more) {
        _cursor = null;
      }
      _hasMore = page.hasMore;
      _loaded = true;
      _appendFailed = false;
    } catch (_) {
      if (!_current) return;
      if (more) {
        _appendFailed = true;
      } else {
        _loadFailed = true;
      }
    } finally {
      _loading = false;
      if (_current) notifyListeners();
    }
  }

  bool _canAct(RecommendationReport report) =>
      _current && !_loading && !_working && _rows.contains(report);

  Future<RecommendationReportDetail?> read(RecommendationReport report) async {
    if (!_canAct(report)) return null;
    _working = true;
    notifyListeners();
    try {
      final detail = await _repository.readDetail(report.id);
      return _current ? detail : null;
    } finally {
      _working = false;
      if (_current) notifyListeners();
    }
  }

  Future<RecommendationReviewResult> publish(
    RecommendationReport report,
    RecommendationReportDetail detail,
    RecommendationMaterialReview review,
  ) {
    final version = detail.version;
    if (version == null ||
        version.isEmpty ||
        detail.suspended ||
        !review.complete) {
      return Future.value(RecommendationReviewResult.obsolete);
    }
    return _act(report, () => _repository.publish(report.id, version, review));
  }

  Future<RecommendationReviewResult> keepUnpublished(
    RecommendationReport report,
  ) => _act(report, () async {
    await _repository.keepUnpublished(report.id);
    return RecommendationReviewResult.saved;
  });

  Future<RecommendationReviewResult> setSuspension(
    RecommendationReport report,
    String author,
    bool suspended,
  ) => _act(report, () async {
    await _repository.setSuspension(author, suspended);
    return RecommendationReviewResult.saved;
  }, removeResolved: false);

  Future<RecommendationReviewResult> _act(
    RecommendationReport report,
    Future<RecommendationReviewResult> Function() action, {
    bool removeResolved = true,
  }) async {
    if (!_canAct(report)) return RecommendationReviewResult.obsolete;
    _working = true;
    notifyListeners();
    try {
      final result = await action();
      if (!_current) return RecommendationReviewResult.obsolete;
      if (removeResolved && result == RecommendationReviewResult.saved) {
        // The server closes all pending reports for the same content.
        _rows = List.unmodifiable(
          _rows.where((row) => !row.matchesContent(report)),
        );
      } else if (result == RecommendationReviewResult.unavailable) {
        _rows = List.unmodifiable(_rows.where((row) => row.id != report.id));
      }
      return result;
    } catch (_) {
      return _current
          ? RecommendationReviewResult.failed
          : RecommendationReviewResult.obsolete;
    } finally {
      _working = false;
      if (_current) notifyListeners();
    }
  }
}
