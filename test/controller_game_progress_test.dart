import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_progress.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/service_game.dart';

final _today = DateTime(2026, 10, 15);
ModelGameUser _row(
  String? id,
  DateTime date, {
  num score = 10,
  bool passed = true,
}) => ModelGameUser(id: id, createdAt: date, score: score, isPass: passed);

class _Service extends ServiceGame {
  List<ModelGameUser> page = [];
  List<ModelGameUser> older = [];
  bool more = false;
  bool fail = false;
  DateTime? latest;
  Completer<List<ModelGameUser>>? pendingPage;
  Completer<DateTime?>? pendingLatest;
  final ranges = <(DateTime, DateTime, bool)>[];

  @override
  Future<GameProgressWindow> fetchUserProgressWindow({
    required String userName,
    required String gameType,
    required String gameName,
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) async {
    ranges.add((dateFrom, dateTo, includeLatestFallback));
    if (fail) throw StateError('offline');
    final rows = pendingPage == null
        ? (includeLatestFallback ? page : older)
        : await pendingPage!.future;
    DateTime? next;
    if (more) {
      next = !includeLatestFallback && pendingLatest != null
          ? await pendingLatest!.future
          : (latest ?? dateFrom.subtract(const Duration(days: 1)));
    }
    return GameProgressWindow(
      rows: rows,
      highestPassedLevel: 2,
      nextDate: next,
    );
  }
}

ControllerGameProgress _controller(_Service service) => ControllerGameProgress(
  service: service,
  userName: 'reader@example.com',
  now: () => _today,
);

void main() {
  test(
    'history groups local dates and excludes practice from shown totals',
    () async {
      final service = _Service()
        ..page = [
          _row('today', DateTime(2026, 10, 15, 17), score: 30),
          _row('yesterday', DateTime(2026, 10, 14), score: 10),
          _row('same day', DateTime(2026, 10, 15, 8), passed: false),
          _row('practice', _today, score: 999)
            ..gameId = puzzlePracticeGameId('game'),
          ModelGameUser(id: 'undated', score: 5),
        ];
      final c = _controller(service);
      addTearDown(c.dispose);
      expect(c.hasLoaded, isFalse);
      await c.load(gameType: 'language', gameName: 'Speaking');
      expect(c.hasLoaded, isTrue);
      expect(c.history.entries.map((item) => item.date), [
        _today,
        _today,
        DateTime(2026, 10, 14),
        null,
      ]);
      expect(c.history.entries.map((item) => item.startsDay), [
        true,
        false,
        true,
        true,
      ]);
      expect(c.summary.attempts, 4);
      expect(c.summary.passed, 2);
      expect(c.summary.bestScore, 30);
      expect(c.unlockedMaxLevel, 3);
      expect(service.ranges, hasLength(1));
    },
  );
  test('first read and load-more errors have independent retries', () async {
    final service = _Service()
      ..fail = true
      ..more = true
      ..page = [_row('newest', _today)];
    final controller = _controller(service);
    addTearDown(controller.dispose);
    Future<bool?> first() =>
        controller.load(gameType: 'language', gameName: 'Speaking');
    expect(await first(), isFalse);
    expect(controller.loadError, isNotNull);
    expect(controller.loadMoreError, isNull);
    final firstReadCount = service.ranges.length;
    await controller.loadMore();
    expect(service.ranges, hasLength(firstReadCount));

    service.fail = false;
    expect(await first(), isTrue);
    expect(controller.loadError, isNull);
    service.fail = true;
    await controller.loadMore();
    final failedRange = service.ranges.last;
    expect(controller.loadMoreError, isNotNull);
    expect(controller.loadError, isNull);
    expect(controller.records.single.id, 'newest');

    service.fail = false;
    service.more = false;
    service.older = [_row('older', failedRange.$2)];
    await controller.loadMore();
    expect(service.ranges.last, failedRange);
    expect(controller.records.map((row) => row.id), ['newest', 'older']);
    expect(controller.loadMoreError, isNull);
  });

  test(
    'record snapshot is stable, read-only and isolated from service list',
    () async {
      final service = _Service()..page = [_row('a', _today)];
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      final snapshot = c.records;
      expect(c.records, same(snapshot));
      expect(() => snapshot.clear(), throwsUnsupportedError);
      service.page.add(_row('external', _today));
      expect(c.records.length, 1);
      expect(c.summary.attempts, 1);
      service.page = [_row('new', _today)];
      await c.load(gameType: 'language', gameName: 'Speaking');
      expect(snapshot.single.id, 'a');
      expect(c.records.single.id, 'new');
    },
  );

  test(
    'superseded initial load does not start obsolete progress reads',
    () async {
      final service = _Service();
      final c = _controller(service);
      addTearDown(c.dispose);
      Future<bool?>? newer;
      var started = false;
      c.addListener(() {
        if (!started && c.isLoading) {
          started = true;
          newer = c.load(gameType: 'language', gameName: 'Other');
        }
      });
      expect(await c.load(gameType: 'language', gameName: 'Speaking'), isNull);
      expect(await newer, isTrue);
      expect(service.ranges.length, 1);
    },
  );

  test(
    'superseded load-more does not start an obsolete progress window',
    () async {
      final service = _Service()..more = true;
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      Future<bool?>? newer;
      var started = false;
      c.addListener(() {
        if (!started && c.isLoadingMore) {
          started = true;
          newer = c.load(gameType: 'language', gameName: 'Other');
        }
      });
      await c.loadMore();
      await newer;
      expect(service.ranges, hasLength(2));
      expect(c.isLoadingMore, isFalse);
    },
  );

  test('loads 30-day inclusive window and caches summary', () async {
    final service = _Service()
      ..page = [
        _row('a', _today, score: 12.5),
        _row('b', _today, score: 30, passed: false),
      ];
    final c = _controller(service);
    addTearDown(c.dispose);
    expect(await c.load(gameType: 'language', gameName: 'Speaking'), true);
    expect(service.ranges.single, (
      _today.subtract(const Duration(days: 29)),
      _today,
      true,
    ));
    expect(c.unlockedMaxLevel, 3);
    expect(c.summary.attempts, 2);
    expect(c.summary.passed, 1);
    expect(c.summary.bestScore, 30);
    expect(identical(c.summary, c.summary), true);
  });
  test(
    'latest fallback moves older-data boundary to the actual record',
    () async {
      final fallback = DateTime(2026, 4, 15, 14, 30);
      final service = _Service()..page = [_row('old', fallback)];
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      expect(service.ranges, hasLength(1));
      expect(c.records.single.id, 'old');
      expect(c.hasMore, false);
    },
  );
  test(
    'more skips empty months, deduplicates IDs and preserves rows without IDs',
    () async {
      final oldDate = DateTime(2026, 4, 15);
      final service = _Service()
        ..page = [_row('a', _today)]
        ..latest = oldDate
        ..more = true;
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      service.more = false;
      service.older = [
        _row('a', _today),
        _row('b', oldDate),
        _row(null, oldDate),
        _row('', oldDate),
      ];
      await c.loadMore();
      expect(service.ranges.last, (
        oldDate.subtract(const Duration(days: 29)),
        oldDate,
        false,
      ));
      expect(c.records.length, 4);
      expect(c.summary.attempts, 4);
      expect(c.hasMore, false);
      final readCount = service.ranges.length;
      await c.loadMore();
      expect(service.ranges, hasLength(readCount));
    },
  );
  test('older request cannot overwrite a new game selection', () async {
    final service = _Service()..pendingPage = Completer<List<ModelGameUser>>();
    final c = _controller(service);
    addTearDown(c.dispose);
    final pending = service.pendingPage!;
    final oldRequest = c.load(gameType: 'language', gameName: 'Old');
    service.pendingPage = null;
    service.page = [_row('new', _today)];
    await c.load(gameType: 'language', gameName: 'New');
    pending.complete([_row('old', _today)]);
    expect(await oldRequest, isNull);
    expect(c.records.single.id, 'new');
  });
  test(
    'same-game failure preserves data; switching game clears unrelated records',
    () async {
      final service = _Service()..page = [_row('a', _today)];
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      service.fail = true;
      expect(await c.load(gameType: 'language', gameName: 'Speaking'), false);
      expect(c.records.single.id, 'a');
      expect(c.loadError, isNotNull);
      expect(await c.load(gameType: 'language', gameName: 'Other'), false);
      expect(c.records, isEmpty);
      expect(c.isLoading, false);
      service.fail = false;
      expect(await c.load(gameType: 'language', gameName: 'Other'), true);
      expect(c.loadError, isNull);
    },
  );
  test(
    'duplicate more is ignored; late more cannot append into another game',
    () async {
      final service = _Service()
        ..more = true
        ..page = [_row('a', _today)];
      final c = _controller(service);
      addTearDown(c.dispose);
      await c.load(gameType: 'language', gameName: 'Speaking');
      service.pendingLatest = Completer<DateTime?>();
      final oldMore = c.loadMore();
      final readCount = service.ranges.length;
      await c.loadMore();
      expect(service.ranges, hasLength(readCount));
      service.page = [_row('new', _today)];
      await c.load(gameType: 'language', gameName: 'Other');
      service.pendingLatest!.complete(DateTime(2026, 4, 15));
      await oldMore;
      expect(c.records.single.id, 'new');
      expect(c.isLoadingMore, false);
    },
  );
  test('dispose ignores late completions and notifications', () async {
    final service = _Service()..pendingPage = Completer<List<ModelGameUser>>();
    final c = _controller(service);
    var notifications = 0;
    c.addListener(() => notifications++);
    final request = c.load(gameType: 'language', gameName: 'Speaking');
    final before = notifications;
    c.dispose();
    service.pendingPage!.complete([_row('late', _today)]);
    expect(await request, isNull);
    expect(notifications, before);
    expect(c.records, isEmpty);
  });
}
