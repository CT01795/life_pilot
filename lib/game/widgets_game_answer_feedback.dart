import 'package:flutter/material.dart';
import 'package:life_pilot/game/model_game_answer_feedback.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// This card has no actions: it cannot replay audio or submit an answer.
class GameAnswerFeedbackCard extends StatelessWidget {
  const GameAnswerFeedbackCard({super.key, required this.feedback});

  final GameAnswerFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = Theme.of(context).textTheme;
    final accent =
        (feedback.correct
                ? DashboardNotebookTone.sage
                : DashboardNotebookTone.clay)
            .accent(context);
    final reference = feedback.referenceAnswer;
    final explanation = feedback.explanation;
    return Semantics(
      liveRegion: true,
      child: Card(
        color: notebookPaper(context),
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: accent.withValues(alpha: .32)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    feedback.correct
                        ? Icons.check_circle_outline
                        : Icons.info_outline,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feedback.correct
                          ? loc.gameAnswerCorrect
                          : loc.gameAnswerIncorrect,
                      style: style.titleSmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(loc.gameAnswerSelected(feedback.selectedAnswer)),
              if (reference != null && reference.trim().isNotEmpty)
                Text('${loc.correctAnswer}: $reference'),
              if (explanation != null && explanation.trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('${loc.feedback}: $explanation'),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
