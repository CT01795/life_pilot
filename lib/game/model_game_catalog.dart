import 'package:life_pilot/game/model_game_item.dart';

/// Immutable menu snapshot and the canonical order for both catalog sources.
class ModelGameCatalog {
  /// Keys retain the previous offline practice names and IDs.
  static const offlinePracticeCategories = {
    'Translation (CH-EN)': 'Matching Game',
    'Translation (CH-JP)': 'Matching Game',
    'Translation (CH-KR)': 'Matching Game',
    'Mario Translation': 'Flame',
    'Word Searching': 'Matching Game',
    'Word and Sentence Builder': 'Matching Game',
    'English RPG Adventure': 'Matching Game',
    'Social': 'Social',
    'Puzzle Map': 'STEAM',
    'Monomino': 'STEAM',
    'Polyomino': 'STEAM',
    'Scratch': 'STEAM',
    'Scratch (Maze)': 'STEAM',
  };
  static int compareItems(ModelGameItem a, ModelGameItem b) {
    final type = a.gameType.compareTo(b.gameType);
    if (type != 0) return type;
    final name = a.gameName.compareTo(b.gameName);
    if (name != 0) return name;
    return a.level.compareTo(b.level);
  }

  ModelGameCatalog(Iterable<ModelGameItem> games) {
    final grouped = <String, Map<String, List<ModelGameItem>>>{};
    final index = <(String, String, int), ModelGameItem>{};
    ModelGameItem? first;
    for (final game in games) {
      first ??= game;
      grouped
          .putIfAbsent(game.gameType, () => {})
          .putIfAbsent(game.gameName, () => [])
          .add(game);
      // Match the old firstWhere behavior if duplicate levels exist.
      index.putIfAbsent((game.gameType, game.gameName, game.level), () => game);
    }
    firstGame = first;
    gamesByCategory = Map.unmodifiable({
      for (final category in grouped.entries)
        category.key: Map<String, List<ModelGameItem>>.unmodifiable({
          for (final game in category.value.entries)
            game.key: List<ModelGameItem>.unmodifiable(game.value),
        }),
    });
    _byLevel = Map.unmodifiable(index);
  }

  late final Map<String, Map<String, List<ModelGameItem>>> gamesByCategory;
  late final ModelGameItem? firstGame;
  late final Map<(String, String, int), ModelGameItem> _byLevel;

  ModelGameItem? findGame({String? gameType, String? gameName, int? level}) {
    if (gameType == null || gameName == null || level == null) return null;
    final match = _byLevel[(gameType, gameName, level)];
    if (match != null) return match;
    final levels = gamesByCategory[gameType]?[gameName];
    return levels == null || levels.isEmpty ? null : levels.first;
  }
}
