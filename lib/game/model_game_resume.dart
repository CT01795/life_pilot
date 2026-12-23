import 'package:life_pilot/game/model_game_item.dart';

/// Exact launch bookmark, separate from scored/unlock progress.
typedef ModelGameResume = ({
  String id,
  String category,
  String name,
  int level,
  String bank,
});

ModelGameResume gameResumeFor(ModelGameItem game, String bank) => (
  id: game.id,
  category: game.gameType,
  name: game.gameName,
  level: game.level,
  bank: bank,
);
