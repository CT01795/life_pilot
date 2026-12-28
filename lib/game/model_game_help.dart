enum GameHelpKind {
  grammar,
  sentence,
  speaking,
  translation,
  social,
  wordSearch,
  puzzleMap,
  monomino,
  polyomino,
  scratch,
  scratchMaze,
  marioTranslation;

  List<GameHelpOperation> get operations => switch (this) {
    grammar => const [GameHelpOperation.choose],
    sentence => const [GameHelpOperation.arrange, GameHelpOperation.check],
    speaking => const [GameHelpOperation.microphone],
    translation || social => const [GameHelpOperation.checkOption],
    wordSearch => const [GameHelpOperation.letters, GameHelpOperation.submit],
    puzzleMap => const [
      GameHelpOperation.difficulty,
      GameHelpOperation.drag,
      GameHelpOperation.hint,
      GameHelpOperation.submit,
    ],
    monomino => const [GameHelpOperation.drag, GameHelpOperation.checkPath],
    polyomino => const [
      GameHelpOperation.drag,
      GameHelpOperation.rotate,
      GameHelpOperation.hint,
      GameHelpOperation.submit,
    ],
    scratch ||
    scratchMaze => const [GameHelpOperation.blocks, GameHelpOperation.start],
    marioTranslation => const [
      GameHelpOperation.move,
      GameHelpOperation.jump,
      GameHelpOperation.shoot,
    ],
  };
}

enum GameHelpOperation {
  choose,
  arrange,
  microphone,
  letters,
  difficulty,
  drag,
  rotate,
  blocks,
  start,
  check,
  checkOption,
  checkPath,
  submit,
  hint,
  move,
  jump,
  shoot,
}

enum GameHelpSpeech {
  none,
  available,
  deviceAvailable,
  deviceUnavailable;

  static GameHelpSpeech fromAvailability({
    required bool available,
    required bool deviceOnly,
  }) => deviceOnly
      ? (available ? deviceAvailable : deviceUnavailable)
      : (available ? GameHelpSpeech.available : none);
}
