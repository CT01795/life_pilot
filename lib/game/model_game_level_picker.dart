enum GameLevelBankState { available, unchecked, missing, empty, tooFew, failed }

enum GameLevelBank { builtIn, device, admin, personal }

typedef GameLevelOption = ({
  String id,
  int level,
  bool unlocked,
  bool passed,
  GameLevelBankState bankState,
});

typedef GameLevelPickerData = ({
  String gameName,
  GameLevelBank bank,
  int? selected,
  ({int level, GameLevelBank bank})? lastPlayed,
  bool progressLoading,
  List<GameLevelOption> levels,
});
