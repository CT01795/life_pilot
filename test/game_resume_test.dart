import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/controller_game_list.dart';
import 'package:life_pilot/game/model_game_item.dart';
import 'package:life_pilot/game/model_game_resume.dart';
import 'package:life_pilot/game/question_bank_availability.dart';
import 'package:life_pilot/game/repository_game_resume.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Games extends ServiceGame {
  _Games(this.game);

  final ModelGameItem game;
  bool admin = false;
  final checkedBanks = <String>[];

  @override
  bool get canManageAdminQuestionBank => admin;

  @override
  Future<List<ModelGameItem>> fetchGames({bool force = false}) async => [game];

  @override
  Future<QuestionBankAvailability> getQuestionBankAvailability({
    required String gameName,
    required int level,
    String questionBank = 'admin',
  }) async {
    checkedBanks.add(questionBank);
    if (checkedBanks.length == 1) throw StateError('read failed');
    return QuestionBankAvailability.forGame(
      gameName: gameName,
      questionCount: 3,
    );
  }
}

void main() {
  final game = ModelGameItem(
    id: 'jp-1',
    gameType: 'Translation',
    gameName: 'Translation (CH-JP)',
    level: 1,
  );
  final bookmark = gameResumeFor(game, 'mine');

  test(
    'bookmark preserves the exact launch and is scoped to account and storage',
    () async {
      SharedPreferences.setMockInitialValues({});
      const repository = RepositoryGameResume();
      await repository.write('a@example.test', false, bookmark);
      expect(await repository.read('a@example.test', false), bookmark);
      expect(await repository.read('a@example.test', true), isNull);
      expect(await repository.read('b@example.test', false), isNull);
    },
  );

  test(
    'resume rejects replaced games, missing levels and unavailable banks',
    () async {
      final service = _Games(game);
      final controller = ControllerGameList(serviceGame: service);
      addTearDown(controller.dispose);
      await controller.loadGames();
      expect(controller.resolveResume(bookmark, local: false), same(game));
      expect(controller.resolveResume(bookmark, local: true), isNull);
      expect(
        controller.resolveResume((
          id: 'old-id',
          category: bookmark.category,
          name: bookmark.name,
          level: bookmark.level,
          bank: bookmark.bank,
        ), local: false),
        isNull,
      );
      expect(controller.findExactGame(game.gameType, game.gameName, 2), isNull);
      service.admin = true;
      expect(controller.resolveResume(bookmark, local: false), isNull);
    },
  );

  test('bank read failure can retry the same exact bank', () async {
    final service = _Games(game);
    final controller = ControllerGameList(serviceGame: service);
    addTearDown(controller.dispose);
    expect(await controller.checkBank(bookmark), GameBankIssue.readFailed);
    expect(await controller.checkBank(bookmark), isNull);
    expect(service.checkedBanks, ['mine', 'mine']);
  });
}
