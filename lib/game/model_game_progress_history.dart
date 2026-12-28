import 'package:life_pilot/game/model_game_practice.dart';
import 'package:life_pilot/game/model_game_progress_summary.dart';
import 'package:life_pilot/game/model_game_user.dart';

typedef GameHistoryEntry = ({
  bool startsDay,
  DateTime? date,
  DateTime? time,
  int? level,
  num? score,
  bool? passed,
});

/// Formal attempts already loaded for one game, not an all-time aggregate.
class ModelGameProgressHistory {
  ModelGameProgressHistory.from(List<ModelGameUser> records) {
    final official = [
      for (final row in records)
        if (!isGamePracticeId(row.gameId)) row,
    ];
    summary = ModelGameProgressSummary.from(official);
    final days = <DateTime?, List<ModelGameUser>>{};
    for (final row in official) {
      final time = row.createdAt?.toLocal();
      final day = time == null
          ? null
          : DateTime(time.year, time.month, time.day);
      (days[day] ??= []).add(row);
    }
    final dates = days.keys.whereType<DateTime>().toList()
      ..sort((a, b) => b.compareTo(a));
    entries = List.unmodifiable([
      for (final day in [...dates, if (days.containsKey(null)) null])
        for (final (index, row) in days[day]!.indexed)
          (
            startsDay: index == 0,
            date: day,
            time: row.createdAt?.toLocal(),
            level: row.level,
            score: row.score,
            passed: row.isPass,
          ),
    ]);
  }

  late final ModelGameProgressSummary summary;
  late final List<GameHistoryEntry> entries;
}
