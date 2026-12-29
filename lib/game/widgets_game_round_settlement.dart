import 'package:flutter/material.dart';
import 'package:life_pilot/game/game_public_labels.dart';
import 'package:life_pilot/game/game_exit_guard.dart';
import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/model_game_round_result.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Rebuilds the original launch, never a newly resolved game or question bank.
class GameRoundStage extends StatefulWidget {
  const GameRoundStage({
    super.key,
    required this.identity,
    required this.builder,
  });

  final GameRoundIdentity identity;
  final WidgetBuilder builder;

  static _GameRoundStageState? _of(BuildContext context) =>
      context.findAncestorStateOfType<_GameRoundStageState>();

  static GameRoundIdentity? identityOf(BuildContext context) =>
      _of(context)?.widget.identity;

  static VoidCallback? replayOf(BuildContext context) => _of(context)?.replay;

  @override
  State<GameRoundStage> createState() => _GameRoundStageState();
}

class _GameRoundStageState extends State<GameRoundStage> {
  int _round = 0;

  void replay() {
    if (ModalRoute.of(context)?.isCurrent != true ||
        WidgetsRouteScope.maybeOf(context)?.isCurrent() == false) {
      return;
    }
    setState(() => _round++);
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: ValueKey(_round),
    child: GameExitGuard(
      identity: widget.identity,
      child: Builder(builder: widget.builder),
    ),
  );
}

class GameRoundSettlement extends StatelessWidget {
  const GameRoundSettlement({
    super.key,
    required this.result,
    required this.fallback,
  });

  final GameRoundResult result;
  final GameRoundIdentity fallback;

  @override
  Widget build(BuildContext context) {
    final identity = GameRoundStage.identityOf(context) ?? fallback;
    return Scaffold(
      backgroundColor: notebookPaper(context),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: GameRoundResultCard(
                identity: identity,
                result: result,
                replay: GameRoundStage.replayOf(context),
                back: () => Navigator.pop(context, true),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GameRoundResultCard extends StatelessWidget {
  const GameRoundResultCard({
    super.key,
    required this.identity,
    required this.result,
    required this.back,
    this.replay,
    this.followUp,
  });

  final GameRoundIdentity identity;
  final GameRoundResult result;
  final VoidCallback back;
  final VoidCallback? replay;
  final Widget? followUp;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final tone = result.passed
        ? DashboardNotebookTone.honey
        : DashboardNotebookTone.lilac;
    final bank = switch (identity.bank) {
      null => loc.gameLevelBuiltIn,
      'admin' => loc.adminQuestionBank,
      _ => loc.myQuestionBank,
    };
    final level = identity.level > 0
        ? '${loc.gameLevel} ${identity.level}'
        : loc.gameRoundBonus;
    return GameNotebookCard(
      icon: result.passed ? Icons.emoji_events_outlined : Icons.auto_awesome,
      title: result.passed ? loc.gamePassed : loc.gameRoundTryAgain,
      tone: tone,
      children: [
        Text(
          publicGameLabel(loc, identity.gameName),
          style: theme.textTheme.titleMedium,
        ),
        Text('${loc.questionBank} · $bank'),
        Text(level),
        if (isGamePracticeId(identity.gameId)) ...[
          const SizedBox(height: 8),
          Text(loc.gameRoundPracticeOnly, style: theme.textTheme.bodySmall),
        ],
        const SizedBox(height: 14),
        Text(
          loc.gameScoreValue(result.score),
          style: theme.textTheme.headlineSmall?.copyWith(
            color: tone.accent(context),
            fontWeight: FontWeight.bold,
          ),
        ),
        if (followUp != null) ...[const Divider(height: 24), followUp!],
        const SizedBox(height: 12),
        if (replay != null)
          FilledButton.icon(
            onPressed: replay,
            icon: const Icon(Icons.replay),
            label: Text(loc.replayGameLevel),
          ),
        TextButton(onPressed: back, child: Text(loc.gameRoundBackToLevels)),
      ],
    );
  }
}
