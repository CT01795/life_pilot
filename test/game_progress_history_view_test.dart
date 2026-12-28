import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_progress.dart';
import 'package:life_pilot/game/model_game_user.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_game_progress.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class _ProgressService extends ServiceGame {
  final reads = <(DateTime, DateTime, bool)>[];
  bool failOlder = true;

  @override
  Future<GameProgressWindow> fetchUserProgressWindow({
    required String userName,
    required String gameType,
    required String gameName,
    required DateTime dateFrom,
    required DateTime dateTo,
    required bool includeLatestFallback,
  }) async {
    reads.add((dateFrom, dateTo, includeLatestFallback));
    if (!includeLatestFallback && failOlder) throw StateError('offline');
    return GameProgressWindow(
      rows: includeLatestFallback
          ? [
              for (var index = 0; index < 18; index++)
                ModelGameUser(
                  id: '$index',
                  level: 1,
                  score: 20 + index,
                  createdAt: DateTime(2026, 10, 15, 18 - index),
                  isPass: true,
                ),
            ]
          : [
              ModelGameUser(
                id: 'older',
                level: 1,
                score: 50,
                createdAt: DateTime(2026, 9, 10),
              ),
            ],
      highestPassedLevel: 1,
      nextDate: includeLatestFallback ? DateTime(2026, 9, 10) : null,
    );
  }
}

void main() {
  testWidgets('append failure keeps scroll and retries only the same window', (
    tester,
  ) async {
    final service = _ProgressService();
    final progress = ControllerGameProgress(
      service: service,
      userName: 'reader@example.com',
      now: () => DateTime(2026, 10, 15),
    );
    final scroll = ScrollController();
    addTearDown(progress.dispose);
    addTearDown(scroll.dispose);
    final loc = lookupAppLocalizations(const Locale('en'));
    await progress.load(gameType: 'Language', gameName: 'Translation');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: progress,
            builder: (context, _) => CustomScrollView(
              controller: scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: GameProgressOverview(
                    gameName: 'Translation',
                    summary: progress.summary,
                    unlockedLevels: 2,
                  ),
                ),
                GameHistorySliver(
                  entries: progress.history.entries,
                  isLoading: progress.isLoading,
                  hasLoaded: progress.hasLoaded,
                  failed: progress.loadError != null,
                  hasMore: progress.hasMore,
                  isLoadingMore: progress.isLoadingMore,
                  appendFailed: progress.loadMoreError != null,
                  onRetry: () => fail('Must not reload the first window'),
                  onLoadMore: progress.loadMore,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text(loc.gameHistoryScope), findsOneWidget);
    expect(find.text('${loc.gameHistoryAttempts} · 18'), findsOneWidget);
    expect(find.text('October 15, 2026'), findsOneWidget);
    expect(find.text(loc.myQuestionBank), findsNothing);
    final more = find.text(loc.clickHereToSeeMore);
    await tester.scrollUntilVisible(more, 400);
    await tester.pumpAndSettle();
    final offset = scroll.offset;
    expect(offset, greaterThan(0));
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text(loc.gameHistoryAppendFailed), findsOneWidget);
    expect(scroll.offset, closeTo(offset, 1));
    expect(progress.history.entries.length, 18);
    expect(service.reads, hasLength(2));
    expect(service.reads.last.$3, isFalse);
    service.failOlder = false;
    await tester.tap(find.text(loc.retry));
    await tester.pumpAndSettle();
    expect(service.reads, hasLength(3));
    expect(service.reads[2], service.reads[1]);
    expect(progress.history.entries.length, 19);
    expect(find.text(loc.gameHistoryAppendFailed), findsNothing);
    expect(scroll.offset, closeTo(offset, 1));
  });
}
