import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/game/controller_puzzle_challenge.dart';
import 'package:life_pilot/game/grammar/page_game_grammar.dart';
import 'package:life_pilot/game/sentence/page_game_sentence.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/speaking/page_game_speaking.dart';
import 'package:life_pilot/game/translation/page_game_translation.dart';
import 'package:life_pilot/game/word_search/page_game_word_search.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

/// Common post-win navigation for the five puzzle views.
Future<void> finishPuzzleRound(
  BuildContext context, {
  required String gameId,
  required int level,
  required ServiceOfflineGame? offline,
}) async {
  bool isCurrent() =>
      context.mounted && ModalRoute.of(context)?.isCurrent == true;
  if (!isCurrent()) return;

  final challenge = ControllerPuzzleChallenge.forLevel(level);
  final auth = offline == null ? context.read<ControllerAuth?>() : null;
  final RouteViewScope scope = offline != null
      ? (changes: offline.leaseChanges, isCurrent: () => offline.isUnlocked)
      : auth != null
      ? capturePersonalDataRouteScope(auth)
      : (changes: Listenable.merge(const []), isCurrent: () => true);
  if (!scope.isCurrent()) {
    Navigator.pop(context, true);
    return;
  }
  final available = offline == null
      ? await ControllerPuzzleChallenge.canOfferOnline(
          service: context.read<ServiceGame?>() ?? ServiceGame(),
          challenge: challenge,
        )
      : await ControllerPuzzleChallenge.canOfferOffline(
          offline: offline,
          gameId: gameId,
          challenge: challenge,
        );
  if (!isCurrent()) return;
  if (!available || !scope.isCurrent()) {
    Navigator.pop(context, true);
    return;
  }
  final loc = AppLocalizations.of(context)!;
  final accepted = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (dialog) => AlertDialog(
      title: Text(loc.gamePassed),
      content: Text(loc.puzzleChallengePrompt),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: Text(loc.back),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: Text(loc.gameStart),
        ),
      ],
    ),
  );
  if (!isCurrent()) return;
  if (accepted != true || !scope.isCurrent()) {
    Navigator.pop(context, true);
    return;
  }

  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) {
        final id = offline?.puzzleChallengePracticeId(gameId) ?? gameId;
        const level = ControllerPuzzleChallenge.bonusLevel;
        final bank = offline == null ? 'admin' : 'my';
        final page = switch (challenge) {
          PuzzleChallenge.grammar => PageGameGrammar(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
          ),
          PuzzleChallenge.sentence => PageGameSentence(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
          ),
          PuzzleChallenge.wordSearch => PageGameWordSearch(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
          ),
          PuzzleChallenge.translation =>
            offline == null
                ? PageGameTranslation(
                    gameId: id,
                    gameLevel: level,
                    gameName: challenge.gameName,
                  )
                : PageGameTranslation.offline(
                    offlineSource: offline,
                    offlineOwner: offline.profile.account,
                    onOfflineClosed: offline.clearTranslationBank,
                    gameId: id,
                    gameLevel: level,
                    gameName: challenge.gameName,
                  ),
          PuzzleChallenge.speaking => PageGameSpeaking(
            gameId: id,
            gameLevel: level,
          ),
        };
        return WidgetsRouteScope(
          changes: scope.changes,
          isCurrent: scope.isCurrent,
          child: page,
        );
      },
    ),
  );
  if (isCurrent()) Navigator.pop(context, true);
}
