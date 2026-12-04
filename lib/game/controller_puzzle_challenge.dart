import 'package:life_pilot/game/service_offline_game.dart';

enum PuzzleChallenge {
  grammar('English RPG Adventure'),
  wordSearch('Word Searching'),
  sentence('Word and Sentence Builder'),
  translation('Translation (CH-EN)'),
  speaking('Speaking');

  const PuzzleChallenge(this.gameName);
  final String gameName;
}

class ControllerPuzzleChallenge {
  static const bonusLevel = -1;
  static const questionLevel = 1;

  static PuzzleChallenge forLevel(int level) =>
      PuzzleChallenge.values[level % PuzzleChallenge.values.length];

  static Future<bool> canOfferOffline({
    required ServiceOfflineGame offline,
    required String gameId,
    required PuzzleChallenge challenge,
  }) async {
    if (!offline.isUnlocked ||
        offline.isPracticeId(gameId) ||
        challenge == PuzzleChallenge.speaking) {
      return false;
    }
    try {
      final bank = await offline.getQuestionBankAvailability(
        gameName: challenge.gameName,
        level: questionLevel,
        questionBank: 'my',
      );
      return offline.isUnlocked && bank.canPlay;
    } catch (_) {
      // A failed optional check cannot block leaving a completed level.
      return false;
    }
  }
}
