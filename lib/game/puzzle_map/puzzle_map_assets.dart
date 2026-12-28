class PuzzleMapAsset {
  const PuzzleMapAsset(this.path, this.author, this.original, this.title);

  final String path;
  final String author;
  final String original;
  final String title;

  static const license = 'https://creativecommons.org/licenses/by-sa/3.0/';
  static const licenseName = 'CC BY-SA 3.0';
}

const verifiedPuzzleMaps = <int, PuzzleMapAsset>{
  3: PuzzleMapAsset(
    'assets/maps/penghu.png',
    'Kanguole',
    'https://commons.wikimedia.org/wiki/File:Penghu_administration_(Chinese).svg',
    'Penghu administration (Chinese)',
  ),
  22: PuzzleMapAsset(
    'assets/maps/malaysia.png',
    '蘭斯特',
    'https://commons.wikimedia.org/wiki/File:Malaysia,_administrative_divisions_-_zh_hant_-_colored.svg',
    'Malaysia, administrative divisions – zh hant – colored',
  ),
};

bool isPuzzleMap(String? name) => name?.trim().toLowerCase() == 'puzzle map';

bool isPlayableGameLevel(String? name, int level, int unlockedMaxLevel) =>
    isPuzzleMap(name)
    ? verifiedPuzzleMaps.containsKey(level)
    : level <= unlockedMaxLevel;
