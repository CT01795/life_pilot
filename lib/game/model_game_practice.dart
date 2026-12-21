const gamePracticeIdPrefix = 'offline-practice:';

bool isGamePracticeId(String? id) =>
    id?.startsWith(gamePracticeIdPrefix) == true;

String puzzlePracticeGameId(String id) =>
    '${gamePracticeIdPrefix}puzzle-challenge:$id';
