import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/model_game_progress_history.dart';
import 'package:life_pilot/game/model_game_progress_summary.dart';
import 'package:life_pilot/game/model_game_resume.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/safe_change_notifier.dart';

/// Owns progress windows and derived statistics; contains no navigation or UI.
class ControllerGameProgress extends SafeChangeNotifier {
  ControllerGameProgress({
    required this._service,
    required this.userName,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final ServiceGame _service;
  final String userName;
  final DateTime Function() _now;
  String? _gameType;
  String? _gameName;
  int _generation = 0;
  DateTime? _startDate;
  List<ModelGameUser> _records = const [];
  int _unlockedMaxLevel = 1;
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = false;
  Object? _loadError;
  Object? _loadMoreError;
  bool _hasLoaded = false;
  ModelGameProgressHistory _history = ModelGameProgressHistory.from(const []);

  List<ModelGameUser> get records => _records;
  ModelGameProgressSummary get summary => _history.summary;
  ModelGameProgressHistory get history => _history;
  bool get hasLoaded => _hasLoaded;
  int get unlockedMaxLevel => _unlockedMaxLevel;
  bool get isLoading => _loading;
  bool get isLoadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  Object? get loadError => _loadError;
  Object? get loadMoreError => _loadMoreError;

  Set<(String, int)> passedLevelKeys(String category, String name) => {
    if (_gameType == category && _gameName == name)
      for (final row in _records)
        if (row.isPass == true && row.gameId != null && row.level != null)
          (row.gameId!, row.level!),
  };

  Set<String> recordedAttempts(ModelGameResume item) => {
    if (_gameType == item.category && _gameName == item.name)
      for (final row in _records)
        if (row.gameId == item.id &&
            row.level == item.level &&
            row.id != null &&
            row.id!.isNotEmpty)
          row.id!,
  };

  int? resolveSelectedLevel(Iterable<int> levels, {int? preferredLevel}) {
    int? first;
    int? highestUnlocked;
    for (final level in levels) {
      first ??= level;
      if (level > _unlockedMaxLevel) continue;
      if (level == preferredLevel) return level;
      if (highestUnlocked == null || level > highestUnlocked) {
        highestUnlocked = level;
      }
    }
    return highestUnlocked ?? first;
  }

  bool _isCurrent(int generation) =>
      !notifierDisposed && generation == _generation;

  void _setRecords(List<ModelGameUser> records) {
    _records = List.unmodifiable(records);
    _history = ModelGameProgressHistory.from(_records);
  }

  /// Null means a newer game selection or disposal superseded this request.
  Future<bool?> load({
    required String gameType,
    required String gameName,
  }) async {
    if (notifierDisposed) return null;
    final scopeChanged = gameType != _gameType || gameName != _gameName;
    final generation = ++_generation;
    _gameType = gameType;
    _gameName = gameName;
    if (scopeChanged) {
      _hasLoaded = false;
      _setRecords(const []);
      _unlockedMaxLevel = 1;
      _startDate = null;
      _hasMore = false;
    }
    _loading = true;
    _loadingMore = false;
    _loadError = null;
    _loadMoreError = null;
    _service.invalidateLocalProgress();
    notifyListeners();
    try {
      if (!_isCurrent(generation)) return null;
      final now = _now();
      final today = DateTime(now.year, now.month, now.day);
      var start = today.subtract(const Duration(days: 29));
      final window = await _service.fetchUserProgressWindow(
        userName: userName,
        gameType: gameType,
        gameName: gameName,
        dateFrom: start,
        dateTo: today,
        includeLatestFallback: true,
      );
      if (!_isCurrent(generation)) return null;
      final records = window.rows;
      final fallbackDates = records
          .map((record) => record.createdAt)
          .whereType<DateTime>()
          .where((date) => date.isBefore(start))
          .toList();
      if (records.isNotEmpty && fallbackDates.length == records.length) {
        start = fallbackDates.reduce((a, b) => a.isAfter(b) ? a : b);
      }
      _unlockedMaxLevel = window.highestPassedLevel + 1;
      _setRecords(records);
      _hasLoaded = true;
      _hasMore = window.nextDate != null;
      _startDate = window.nextDate ?? start;
      return true;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) return null;
      _loadError = error;
      logger.e(
        'Load game progress failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    } finally {
      if (_isCurrent(generation)) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  Future<void> loadMore() async {
    if (notifierDisposed ||
        _loading ||
        _loadingMore ||
        _loadError != null ||
        !_hasMore ||
        _startDate == null) {
      return;
    }
    final generation = _generation;
    final gameType = _gameType!;
    final gameName = _gameName!;
    final before = _startDate!;
    _loadingMore = true;
    _loadMoreError = null;
    notifyListeners();
    try {
      if (!_isCurrent(generation)) return;
      final end = DateTime(before.year, before.month, before.day);
      final start = end.subtract(const Duration(days: 29));
      final window = await _service.fetchUserProgressWindow(
        userName: userName,
        gameType: gameType,
        gameName: gameName,
        dateFrom: start,
        dateTo: end,
        includeLatestFallback: false,
      );
      if (!_isCurrent(generation)) return;
      final identified = <String, ModelGameUser>{};
      final unidentified = <ModelGameUser>[];
      for (final row in [..._records, ...window.rows]) {
        final id = row.id;
        if (id == null || id.isEmpty) {
          unidentified.add(row);
        } else {
          identified[id] = row;
        }
      }
      final records = [...identified.values, ...unidentified]
        ..sort(
          (a, b) => (b.createdAt ?? DateTime(0)).compareTo(
            a.createdAt ?? DateTime(0),
          ),
        );
      _setRecords(records);
      _startDate = window.nextDate ?? start;
      _hasMore = window.nextDate != null;
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) return;
      _loadMoreError = error;
      logger.e(
        'Load more game progress failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      if (_isCurrent(generation)) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }
}
