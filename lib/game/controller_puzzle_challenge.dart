import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/service_game.dart';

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
  static const _questionLevel = 1;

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
    final available = await _hasQuestions(offline, challenge, bank: 'my');
    return available && offline.isUnlocked;
  }

  static Future<bool> canOfferOnline({
    required ServiceGame service,
    required PuzzleChallenge challenge,
  }) => _hasQuestions(service, challenge, bank: 'admin');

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
