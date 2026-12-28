import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/game/model_game_progress_history.dart';
import 'package:life_pilot/game/model_game_progress_summary.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';

class GameProgressOverview extends StatelessWidget {
  const GameProgressOverview({
    super.key,
    required this.gameName,
    required this.summary,
    required this.unlockedLevels,
    this.showResumeNote = false,
  });

  final String gameName;
  final ModelGameProgressSummary? summary;
  final int? unlockedLevels;
  final bool showResumeNote;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final format = NumberFormat.decimalPattern(loc.localeName);
    String metric(num? value) => value == null ? '—' : format.format(value);
    return GameNotebookCard(
      icon: Icons.insights_outlined,
      title: loc.gameProgressNote,
      tone: DashboardNotebookTone.honey,
      children: [
        Text(gameName, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            Chip(
              label: Text(
                '${loc.gameUnlockedLevels} · ${metric(unlockedLevels)}',
              ),
            ),
            Chip(
              label: Text(
                '${loc.gameHistoryAttempts} · ${metric(summary?.attempts)}',
              ),
            ),
            Chip(
              label: Text(
                '${loc.gameHistoryPasses} · ${metric(summary?.passed)}',
              ),
            ),
            Chip(
              label: Text(
                '${loc.gameHistoryBest} · ${metric(summary?.bestScore)}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          loc.gameHistoryScope,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (showResumeNote) ...[
          const SizedBox(height: 8),
          Text(loc.gameResumeUnknown),
        ],
      ],
    );
  }
}

class GameHistorySliver extends StatelessWidget {
  const GameHistorySliver({
    super.key,
    required this.entries,
    required this.isLoading,
    required this.hasLoaded,
    required this.failed,
    required this.hasMore,
    required this.isLoadingMore,
    required this.appendFailed,
    required this.onRetry,
    required this.onLoadMore,
  });

  final List<GameHistoryEntry> entries;
  final bool isLoading, hasLoaded, failed, hasMore, isLoadingMore, appendFailed;
  final VoidCallback onRetry, onLoadMore;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final date = DateFormat.yMMMMd(loc.localeName);
    final time = DateFormat.jm(loc.localeName);
    final ink = DashboardNotebookTone.lilac.accent(context);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(
              top: 16,
              bottom: 8,
              left: 8,
              right: 8,
            ),
            child: Text(
              loc.gameHistoryTitle,
              style: theme.textTheme.titleLarge,
            ),
          ),
        ),
        if (failed)
          SliverToBoxAdapter(child: WidgetsLoadError(onRetry: onRetry)),
        if (isLoading)
          SliverToBoxAdapter(
            child: LinearProgressIndicator(
              key: const ValueKey('game-progress-refreshing'),
              semanticsLabel: loc.refreshList,
            ),
          ),
        if (hasLoaded && entries.isEmpty && !hasMore && !failed && !isLoading)
          SliverToBoxAdapter(
            child: GameNotebookCard(
              icon: Icons.history_outlined,
              title: loc.gameNoRecords,
              children: const [],
            ),
          ),
        SliverList.builder(
          itemCount: entries.length,
          addAutomaticKeepAlives: false,
          itemBuilder: (context, index) {
            final item = entries[index];
            final day = item.date;
            final played = item.time;
            final level = item.level;
            final score = item.score;
            final passed = item.passed;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (item.startsDay)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                    child: Semantics(
                      header: true,
                      child: Text(
                        day == null
                            ? loc.gameHistoryUnknownDate
                            : date.format(day),
                        style: theme.textTheme.titleSmall?.copyWith(color: ink),
                      ),
                    ),
                  ),
                Card(
                  color: notebookPaper(context),
                  elevation: 0,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    leading: Icon(
                      passed == true
                          ? Icons.emoji_events_outlined
                          : Icons.flag_outlined,
                      color: ink,
                    ),
                    title: Text(
                      [
                        if (level != null)
                          level > 0
                              ? '${loc.gameLevel} $level'
                              : loc.gameRoundBonus,
                        if (played != null) time.format(played),
                        if (level == null && played == null)
                          loc.gameHistoryTitle,
                      ].join(' · '),
                    ),
                    subtitle: Text(
                      [
                        if (score != null) loc.gameScoreValue(score),
                        if (passed != null)
                          passed ? loc.gamePassed : loc.gameFailed,
                      ].join(' · '),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        if (hasMore || entries.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  Text(appendFailed ? loc.gameHistoryAppendFailed : ''),
                  if (hasMore)
                    isLoadingMore
                        ? const SizedBox.square(
                            dimension: 48,
                            child: Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : TextButton(
                            onPressed: isLoading || failed ? null : onLoadMore,
                            child: Text(
                              appendFailed ? loc.retry : loc.clickHereToSeeMore,
                            ),
                          )
                  else
                    Text(loc.noMoreData),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
