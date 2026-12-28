import 'package:flutter/material.dart';
import 'package:life_pilot/game/model_game_help.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class GameHelpButton extends StatelessWidget {
  const GameHelpButton({
    super.key,
    required this.kind,
    this.speech = GameHelpSpeech.none,
    this.pause,
  });

  final GameHelpKind kind;
  final GameHelpSpeech speech;

  /// Optional for an automatically running game: returns a resume callback.
  final VoidCallback? Function()? pause;

  Future<void> _open(BuildContext context) async {
    final route = ModalRoute.of(context);
    if (route?.isCurrent == false) return;
    final scope =
        WidgetsRouteScope.maybeOf(context) ??
        (changes: const AlwaysStoppedAnimation(false), isCurrent: () => true);
    final canReplay = GameRoundStage.identityOf(context) != null;
    await runWithSourceRouteScope(context, scope, (helpScope) async {
      final resume = pause?.call();
      try {
        await showProtectedDialog<void>(
          context: context,
          scope: helpScope,
          builder: (_) => _GameHelpNotebook(
            kind: kind,
            speech: speech,
            canReplay: canReplay,
          ),
        );
      } finally {
        if (helpScope.isCurrent()) resume?.call();
      }
    });
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.gameInstructions,
    icon: const Icon(Icons.help_outline),
    onPressed: () => _open(context),
  );
}

class _GameHelpNotebook extends StatelessWidget {
  const _GameHelpNotebook({
    required this.kind,
    required this.speech,
    required this.canReplay,
  });

  final GameHelpKind kind;
  final GameHelpSpeech speech;
  final bool canReplay;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final goal = switch (kind) {
      GameHelpKind.grammar => loc.gameInstructionsGrammar,
      GameHelpKind.sentence => loc.gameInstructionsSentence,
      GameHelpKind.speaking => loc.gameInstructionsSpeaking,
      GameHelpKind.translation => loc.gameInstructionsTranslation,
      GameHelpKind.social => loc.gameInstructionsSocial,
      GameHelpKind.wordSearch => loc.gameInstructionsWordSearch,
      GameHelpKind.puzzleMap => loc.gameInstructionsPuzzleMap,
      GameHelpKind.monomino => loc.gameInstructionsMonomino,
      GameHelpKind.polyomino => loc.gameInstructionsPolyomino,
      GameHelpKind.scratch => loc.gameInstructionsScratch,
      GameHelpKind.scratchMaze => loc.gameInstructionsScratchMaze,
      GameHelpKind.marioTranslation => loc.gameInstructionsMarioTranslation,
    };
    final voice = switch (speech) {
      GameHelpSpeech.none => null,
      GameHelpSpeech.available => loc.gameHelpRead,
      GameHelpSpeech.deviceAvailable => loc.gameHelpReadOnDevice,
      GameHelpSpeech.deviceUnavailable => loc.gameHelpNoDeviceVoice,
    };
    final replay = switch (kind) {
      GameHelpKind.monomino => loc.gameHelpResetBoard,
      GameHelpKind.scratch ||
      GameHelpKind.scratchMaze => loc.gameHelpRerunBlocks,
      _ when canReplay => loc.gameHelpReplayAfterRound,
      _ => null,
    };
    final style = Theme.of(context).textTheme;
    final ink = DashboardNotebookTone.sage.accent(context);
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      title: Text(loc.gameInstructions),
      scrollable: true,
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GameNotebookCard(
                icon: Icons.flag_outlined,
                title: loc.gameHelpGoal,
                tone: DashboardNotebookTone.honey,
                children: [Text(goal)],
              ),
              const SizedBox(height: 12),
              Text(loc.gameHelpControls, style: style.titleSmall),
              for (final operation in kind.operations)
                _GameHelpLine(
                  ink: ink,
                  instruction: switch (operation) {
                    GameHelpOperation.choose => (
                      Icons.touch_app_outlined,
                      loc.gameHelpChoose,
                    ),
                    GameHelpOperation.arrange => (
                      Icons.drag_indicator,
                      loc.gameHelpArrange,
                    ),
                    GameHelpOperation.microphone => (
                      Icons.mic_none,
                      '${loc.startSpeaking} · ${loc.finishSpeaking}',
                    ),
                    GameHelpOperation.letters => (
                      Icons.abc,
                      loc.gameHelpLetters,
                    ),
                    GameHelpOperation.difficulty => (
                      Icons.tune,
                      loc.gameHelpDifficulty,
                    ),
                    GameHelpOperation.drag => (
                      Icons.open_with,
                      loc.gameHelpDrag,
                    ),
                    GameHelpOperation.rotate => (
                      Icons.rotate_right,
                      loc.gameHelpRotate,
                    ),
                    GameHelpOperation.blocks => (
                      Icons.extension_outlined,
                      loc.gameHelpBlocks,
                    ),
                    GameHelpOperation.start => (
                      Icons.play_arrow,
                      loc.scratchTryRun,
                    ),
                    GameHelpOperation.check => (
                      Icons.check_circle_outline,
                      loc.check,
                    ),
                    GameHelpOperation.checkOption => (
                      Icons.check_circle_outline,
                      loc.checkOption,
                    ),
                    GameHelpOperation.checkPath => (
                      Icons.check_circle_outline,
                      loc.checkPath,
                    ),
                    GameHelpOperation.submit => (
                      Icons.check_circle_outline,
                      loc.submitAnswer,
                    ),
                    GameHelpOperation.hint => (
                      Icons.lightbulb_outline,
                      loc.hint,
                    ),
                    GameHelpOperation.move => (
                      Icons.swap_horiz,
                      '${loc.moveLeft} / ${loc.moveRight}',
                    ),
                    GameHelpOperation.jump => (Icons.arrow_upward, loc.jump),
                    GameHelpOperation.shoot => (Icons.bolt_outlined, loc.shoot),
                  },
                ),
              if (voice != null || replay != null)
                ExpansionTile(
                  initiallyExpanded: speech == GameHelpSpeech.deviceUnavailable,
                  tilePadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lightbulb_outline),
                  title: Text(loc.gameHelpTips),
                  children: [
                    if (kind == GameHelpKind.scratchMaze)
                      _GameHelpLine(
                        ink: ink,
                        instruction: (Icons.grid_on, loc.gameHelpMazeStep),
                      ),
                    if (voice != null)
                      _GameHelpLine(
                        ink: ink,
                        instruction: (
                          speech == GameHelpSpeech.deviceUnavailable
                              ? Icons.volume_off_outlined
                              : Icons.volume_up_outlined,
                          voice,
                        ),
                      ),
                    if (replay != null)
                      _GameHelpLine(
                        ink: ink,
                        instruction: (Icons.replay, replay),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.close),
        ),
      ],
    );
  }
}

class _GameHelpLine extends StatelessWidget {
  const _GameHelpLine({required this.ink, required this.instruction});

  final Color ink;
  final (IconData, String) instruction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Icon(instruction.$1, color: ink, size: 21),
        const SizedBox(width: 10),
        Expanded(child: Text(instruction.$2)),
      ],
    ),
  );
}

/// Gives text/audio game controls one consistent hint. Hovering never starts
/// playback; audio is played only after the user presses the control.
class GameSpeechTooltip extends StatelessWidget {
  const GameSpeechTooltip({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Tooltip(
      message: loc.pressToPlayAudio,
      child: MouseRegion(cursor: SystemMouseCursors.click, child: child),
    );
  }
}
