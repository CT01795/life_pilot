import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/game/controller_puzzle_challenge.dart';
import 'package:life_pilot/game/grammar/page_game_grammar.dart';
import 'package:life_pilot/game/model_game_round_result.dart';
import 'package:life_pilot/game/sentence/page_game_sentence.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/speaking/page_game_speaking.dart';
import 'package:life_pilot/game/translation/page_game_translation.dart';
import 'package:life_pilot/game/word_search/page_game_word_search.dart';
import 'package:life_pilot/game/widgets_game_round_settlement.dart';
import 'package:life_pilot/local_storage/local_data_store.dart'
    show DataStorageLocation;
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';

enum _PuzzleAction { back, replay }

/// The existing optional challenge check is independent of the round result.
Future<void> finishPuzzleRound(
  BuildContext context, {
  required String gameId,
  required int level,
  required ServiceOfflineGame? offline,
  required String gameName,
  required GameRoundResult result,
  VoidCallback? tryAgain,
}) async {
  final source = ModalRoute.of(context);
  bool isCurrent() => context.mounted && source?.isCurrent == true;
  if (!isCurrent()) return;

  final challenge = ControllerPuzzleChallenge.forLevel(level);
  final auth = offline == null ? context.read<ControllerAuth?>() : null;
  final RouteViewScope scope = offline != null
      ? (changes: offline.leaseChanges, isCurrent: () => offline.isUnlocked)
      : auth != null
      ? capturePersonalDataRouteScope(auth)
      : (changes: Listenable.merge(const []), isCurrent: () => true);
  if (!scope.isCurrent()) return;
  final service = offline ?? context.read<ServiceGame?>() ?? ServiceGame();
  final deviceOnly = auth?.preferredStorage == DataStorageLocation.local;
  final identity =
      GameRoundStage.identityOf(context) ??
      (gameName: gameName, gameId: gameId, level: level, bank: null);
  final replay = tryAgain ?? GameRoundStage.replayOf(context);
  await runWithSourceRouteScope(
    context,
    inheritRouteViewScope(context, scope),
    (scope) async {
      final action = await showProtectedDialog<Object>(
        context: context,
        scope: scope,
        builder: (_) => _PuzzleRoundDialog(
          identity: identity,
          result: result,
          canReplay: replay != null,
          load: () => ControllerPuzzleChallenge.prepareLaunch(
            service: service,
            offline: offline,
            deviceOnly: deviceOnly,
            gameId: gameId,
            challenge: challenge,
            isCurrent: scope.isCurrent,
          ),
        ),
      );
      if (!isCurrent() || !scope.isCurrent()) return;
      if (action == _PuzzleAction.replay) {
        replay?.call();
      } else if (action == _PuzzleAction.back) {
        Navigator.pop(context, true);
      } else if (action is PuzzleChallengeLaunch) {
        await _openChallenge(context, action, scope, service, offline);
        if (isCurrent() && scope.isCurrent()) Navigator.pop(context, true);
      }
    },
  );
}

Future<void> _openChallenge(
  BuildContext context,
  PuzzleChallengeLaunch launch,
  RouteViewScope scope,
  ServiceGame service,
  ServiceOfflineGame? offline,
) async {
  await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) {
        final (gameId: id, :level, questionBank: bank, :challenge) = launch;
        Widget page(BuildContext _) => switch (challenge) {
          PuzzleChallenge.grammar => PageGameGrammar(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
            service: service,
          ),
          PuzzleChallenge.sentence => PageGameSentence(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
            service: service,
          ),
          PuzzleChallenge.wordSearch => PageGameWordSearch(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            offline: offline,
            service: service,
          ),
          PuzzleChallenge.translation =>
            offline == null
                ? PageGameTranslation(
                    gameId: id,
                    gameLevel: level,
                    gameName: challenge.gameName,
                    questionBank: bank,
                    service: service,
                  )
                : PageGameTranslation.offline(
                    offlineSource: offline,
                    offlineOwner: offline.profile.account,
                    gameId: id,
                    gameLevel: level,
                    gameName: challenge.gameName,
                  ),
          PuzzleChallenge.speaking => PageGameSpeaking(
            gameId: id,
            gameLevel: level,
            questionBank: bank,
            service: service,
          ),
        };
        return WidgetsRouteScope(
          changes: scope.changes,
          isCurrent: scope.isCurrent,
          child: GameRoundStage(
            identity: (
              gameName: challenge.gameName,
              gameId: id,
              level: level,
              bank: bank,
            ),
            builder: page,
          ),
        );
      },
    ),
  );
}

class _PuzzleRoundDialog extends StatefulWidget {
  const _PuzzleRoundDialog({
    required this.identity,
    required this.result,
    required this.canReplay,
    required this.load,
  });

  final GameRoundIdentity identity;
  final GameRoundResult result;
  final bool canReplay;
  final Future<PuzzleChallengeLaunch?> Function() load;

  @override
  State<_PuzzleRoundDialog> createState() => _PuzzleRoundDialogState();
}

class _PuzzleRoundDialogState extends State<_PuzzleRoundDialog> {
  late var _request = widget.result.passed ? widget.load() : null;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final request = _request;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GameRoundResultCard(
            identity: widget.identity,
            result: widget.result,
            back: () => Navigator.pop(context, _PuzzleAction.back),
            replay: widget.canReplay
                ? () => Navigator.pop(context, _PuzzleAction.replay)
                : null,
            followUp: request == null
                ? null
                : FutureBuilder(
                    future: request,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      if (snapshot.hasError) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(loc.gameBankReadFailed),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _request = widget.load();
                                });
                              },
                              child: Text(loc.retry),
                            ),
                          ],
                        );
                      }
                      if (snapshot.data case final launch?) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(loc.puzzleChallengePrompt),
                            TextButton(
                              onPressed: () => Navigator.pop(context, launch),
                              child: Text(loc.gameStart),
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
