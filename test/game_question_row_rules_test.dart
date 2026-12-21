import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/game_question_row_rules.dart';

void main() {
  test(
    'Mario shares the Chinese–English bank and excludes unusable options',
    () {
      Map<String, dynamic> row(
        String answer, {
        String group = '英翻中',
        int level = 1,
        bool active = true,
      }) => {
        'question': 'prompt',
        'answer': answer,
        'group': group,
        'level': level,
        'is_active': active,
      };
      final questions = GameQuestionRowRules.marioQuestions([
        row('one'),
        row(' ONE '),
        row('two'),
        row('three'),
        row('日本語', group: '中翻日'),
        row('한국어', group: '中翻韓'),
        row('later', level: 2),
        row('inactive', active: false),
        row('  '),
      ], 1);
      expect(questions.map((item) => item['answer']), ['one', 'two', 'three']);
    },
  );

  test('playable rows require active status and a level within the limit', () {
    expect(
      GameQuestionRowRules.isPlayableAtLevel({
        'is_active': true,
        'level': '2',
      }, 2),
      isTrue,
    );
    expect(
      GameQuestionRowRules.isPlayableAtLevel({
        'is_active': true,
        'level': 3,
      }, 2),
      isFalse,
    );
    expect(
      GameQuestionRowRules.isPlayableAtLevel({
        'is_active': false,
        'level': 1,
      }, 2),
      isFalse,
    );
    expect(
      GameQuestionRowRules.isPlayableAtLevel({
        'is_active': 'true',
        'level': 1,
      }, 2),
      isFalse,
    );
  });

  test('missing or malformed levels retain the existing level-one default', () {
    for (final row in [
      <String, dynamic>{'is_active': true},
      <String, dynamic>{'is_active': true, 'level': 'invalid'},
    ]) {
      expect(GameQuestionRowRules.isPlayableAtLevel(row, 1), isTrue);
      expect(GameQuestionRowRules.isPlayableAtLevel(row, 0), isFalse);
    }
  });

  test('playable translation and word-search rows enforce source groups', () {
    final row = <String, dynamic>{
      'is_active': true,
      'level': 1,
      'group': '日翻中句子',
    };
    expect(
      GameQuestionRowRules.isPlayableAtLevel(
        row,
        1,
        gameName: 'Translation (CH-JP)',
      ),
      isTrue,
    );
    expect(
      GameQuestionRowRules.isPlayableAtLevel(
        row,
        1,
        gameName: 'Translation (CH-EN)',
      ),
      isFalse,
    );
    expect(
      GameQuestionRowRules.isPlayableAtLevel(
        row,
        1,
        gameName: 'Word Searching',
      ),
      isFalse,
    );
    row['group'] = '英翻中Word';
    expect(
      GameQuestionRowRules.isPlayableAtLevel(
        row,
        1,
        gameName: 'Word Searching',
      ),
      isTrue,
    );
  });

  test('callers without a group constraint preserve all active groups', () {
    expect(
      GameQuestionRowRules.isPlayableAtLevel({
        'is_active': true,
        'level': 1,
        'group': 'custom',
      }, 1),
      isTrue,
    );
  });

  final rows = <Map<String, dynamic>>[
    {
      'id': 'q1',
      'question': 'Hello_World',
      'answer': '你好 世界',
      'group': 'English',
    },
  ];

  bool duplicates(
    Iterable<Map<String, dynamic>> candidates, {
    required String question,
    required String answer,
    required String group,
    String? excludingId,
  }) => candidates.any(
    (row) => GameQuestionRowRules.isDuplicateRow(
      row,
      questionKey: GameQuestionRowRules.duplicateKey(question),
      answerKey: GameQuestionRowRules.duplicateKey(answer),
      groupKey: group.trim().toLowerCase(),
      excludingId: excludingId,
    ),
  );

  test('duplicate keys ignore case whitespace and underscores', () {
    expect(
      GameQuestionRowRules.duplicateKey('  HELLO_\nWorld\t'),
      'helloworld',
    );
    expect(GameQuestionRowRules.duplicateKey(null), '');
    expect(GameQuestionRowRules.duplicateKey('hello-world'), 'hello-world');
  });

  test('duplicate detection compares both texts within the same group', () {
    expect(
      duplicates(
        rows,
        question: 'hello world',
        answer: '你好世界',
        group: ' english ',
      ),
      isTrue,
    );
    expect(
      duplicates(
        rows,
        question: 'hello world',
        answer: 'different',
        group: 'English',
      ),
      isFalse,
    );
    expect(
      duplicates(
        rows,
        question: 'hello world',
        answer: '你好世界',
        group: 'Japanese',
      ),
      isFalse,
    );
  });

  test('editing excludes the current question but not other duplicates', () {
    expect(
      duplicates(
        rows,
        question: 'hello world',
        answer: '你好世界',
        group: 'English',
        excludingId: 'q1',
      ),
      isFalse,
    );
    expect(
      duplicates(
        [
          ...rows,
          {...rows.first, 'id': 'q2'},
        ],
        question: 'hello world',
        answer: '你好世界',
        group: 'English',
        excludingId: 'q1',
      ),
      isTrue,
    );
  });

  test(
    'status filtering preserves strict boolean and unknown-status behavior',
    () {
      for (final value in [true, false, null, 'true']) {
        expect(GameQuestionRowRules.matchesStatus(value, 'all'), isTrue);
        expect(
          GameQuestionRowRules.matchesStatus(value, 'active'),
          value == true,
        );
        expect(
          GameQuestionRowRules.matchesStatus(value, 'inactive'),
          value != true,
        );
        expect(GameQuestionRowRules.matchesStatus(value, 'unknown'), isFalse);
      }
    },
  );
}
