import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';

/// Pure question-row rules shared by storage and search operations.
class GameQuestionRowRules {
  const GameQuestionRowRules._();

  static final _duplicateSeparators = RegExp(r'[\s_]+');

  static bool isPlayableAtLevel(
    Map<String, dynamic> row,
    int level, {
    String? gameName,
  }) =>
      row['is_active'] == true &&
      (tryParseIntValue(row['level']) ?? 1) <= level &&
      (gameName == null ||
          GameQuestionSourceRules.groupMatchesGame(
            gameName,
            parseStringValue(row['group']),
          ));

  static List<Map<String, dynamic>> marioQuestions(
    Iterable<Map<String, dynamic>> rows,
    int level,
  ) {
    final answers = <String>{};
    return [
      for (final row in rows)
        if (isPlayableAtLevel(
              row,
              level,
              gameName: GameQuestionSourceRules.chineseEnglishBank,
            ) &&
            row['question'] is String &&
            (row['question'] as String).trim().isNotEmpty &&
            row['answer'] is String &&
            (row['answer'] as String).trim().isNotEmpty &&
            answers.add((row['answer'] as String).trim().toLowerCase()))
          row,
    ];
  }

  static String duplicateKey(Object? value) => parseStringValue(
    value,
  ).toLowerCase().replaceAll(_duplicateSeparators, '');

  static bool matchesStatus(Object? isActive, String status) {
    final active = isActive == true;
    return status == 'all' ||
        (status == 'active' && active) ||
        (status == 'inactive' && !active);
  }

  static bool isDuplicateRow(
    Map row, {
    required String questionKey,
    required String answerKey,
    required String groupKey,
    String? excludingId,
  }) =>
      parseOptionalStringValue(row[Fields.id]) != excludingId &&
      normalizeStringValue(row['group']) == groupKey &&
      duplicateKey(row['question']) == questionKey &&
      duplicateKey(row['answer']) == answerKey;
}
