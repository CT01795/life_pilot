import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/model_game_practice.dart';

enum PuzzleChallenge {
  grammar('English RPG Adventure'),
  wordSearch('Word Searching'),
  sentence('Word and Sentence Builder'),
  translation('Translation (CH-EN)'),
  speaking('Speaking');

  const PuzzleChallenge(this.gameName);
  final String gameName;
}

typedef PuzzleChallengeLaunch = ({
  PuzzleChallenge challenge,
  String gameId,
  int level,
  String questionBank,
});

class ControllerPuzzleChallenge {
  static const _bonusLevel = -1;
  static const _questionLevel = 1;

  static PuzzleChallenge forLevel(int level) =>
      PuzzleChallenge.values[level % PuzzleChallenge.values.length];

  static Future<PuzzleChallengeLaunch?> prepareLaunch({
    required ServiceGame service,
    ServiceOfflineGame? offline,
    required bool deviceOnly,
    required String gameId,
    required PuzzleChallenge challenge,
    required bool Function() isCurrent,
  }) async {
    final local = deviceOnly || offline != null;
    bool active() => isCurrent() && offline?.isUnlocked != false;
    if (!active() ||
        isGamePracticeId(gameId) ||
        (local && challenge == PuzzleChallenge.speaking)) {
      return null;
    }
    final bank = local ? 'my' : 'admin';
    if (!await _hasQuestions(offline ?? service, challenge, bank: bank) ||
        !active()) {
      return null;
    }
    return (
      challenge: challenge,
      gameId: local ? puzzlePracticeGameId(gameId) : gameId,
      level: _bonusLevel,
      questionBank: bank,
    );
  }

  static Future<bool> _hasQuestions(
    ServiceGame source,
    PuzzleChallenge challenge, {
    required String bank,
  }) async {
    try {
      final availability = await source.getQuestionBankAvailability(
        gameName: challenge.gameName,
        level: _questionLevel,
        questionBank: bank,
      );
      return availability.canPlay;
    } catch (_) {
      // A failed optional check cannot block leaving a completed level.
      return false;
    }
  }
}
