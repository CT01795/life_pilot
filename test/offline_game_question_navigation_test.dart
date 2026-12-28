import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/repository_offline_profiles.dart';
import 'package:life_pilot/game/page_game_list.dart';
import 'package:life_pilot/game/page_game_my_questions.dart';
import 'package:life_pilot/game/page_game_question_create.dart';
import 'package:life_pilot/game/service_offline_game.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/repository_game_resume.dart';
import 'package:life_pilot/game/steam_monomino/page_game_steam_monomino.dart';
import 'package:life_pilot/game/widgets_offline_game_lease.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'offline question actions open the selected bank and level directly',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const account = 'game-device@example.test';
      const game = 'Translation (CH-JP)';
      SharedPreferences.setMockInitialValues({});
      final (db, access, store) =
          await tester.runAsync(() async {
            final db = await databaseFactoryMemory.openDatabase(
              'offline-question-navigation',
            );
            final store = LocalDataStore.withDatabase(db);
            final access = ControllerOfflineAccess(
              RepositoryOfflineProfiles(store),
            );
            await store.setPreferredLocation(
              account,
              DataStorageLocation.local,
            );
            await access.profiles.enroll(
              account: account,
              userId: 'device',
              pin: '12345678',
              planEnd: null,
              modules: {'game': null},
              isCurrent: () => true,
            );
            expect(await access.unlock(account, '12345678'), isTrue);
            await store.writeGameCatalogSnapshot(
              account,
              version: 'version',
              rows: [
                for (final level in [1, 2])
                  {
                    'id': 'jp-$level',
                    'game_type': 'Translation',
                    'game_name': game,
                    'level': level,
                  },
              ],
            );
            await store.put(
              owner: account,
              resource: TableNames.gameUser,
              id: 'passed',
              data: {
                'id': 'passed',
                'game_id': 'jp-1',
                'name': account,
                'is_pass': true,
                'created_at': DateTime.now().toIso8601String(),
              },
            );
            await const RepositoryGameResume().write(account, true, (
              id: 'jp-1',
              category: 'Translation',
              name: game,
              level: 1,
              bank: 'my',
            ));
            return (db, access, store);
          }) ??
          (throw StateError('fixture not initialized'));
      addTearDown(() async {
        access.dispose();
        await db.close();
      });
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 150));
        }
      }

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: PageGameList.offline(
            offline: ServiceOfflineGame(access, access.active!),
          ),
        ),
      );
      final loc = lookupAppLocalizations(const Locale('en'));
      expect(find.widgetWithText(AppBar, loc.game), findsOneWidget);
      await settle();
      final resume = find.text(loc.gameContinue).last;
      await tester.tap(resume);
      await settle();
      final notDownloaded = find.text(loc.gameBankNotDownloaded);
      await tester.scrollUntilVisible(
        notDownloaded,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(notDownloaded, findsOneWidget);
      expect(find.text('${loc.gameLevel} 1'), findsOneWidget);
      await tester.runAsync(
        () => store.put(
          owner: account,
          resource: GameQuestionSourceRules.translationTable,
          id: 'not-this-level',
          data: {
            'id': 'not-this-level',
            'group': '日翻中',
            'level': 2,
            'question': 'こんにちは',
            'answer': '你好',
          },
        ),
      );
      final play = find.text(loc.gameStart);
      await tester.ensureVisible(play);
      await tester.pumpAndSettle();
      await tester.tap(play);
      await settle();
      expect(find.text(loc.gameBankNoPlayable), findsOneWidget);
      expect(find.text('${loc.gameLevel} 1'), findsOneWidget);
      final practiceCategory = find
          .byType(DropdownButtonFormField<String>)
          .first;
      await tester.ensureVisible(practiceCategory);
      await tester.tap(practiceCategory);
      await tester.pumpAndSettle();
      await tester.tap(find.text('STEAM').last);
      await settle();
      final practicePicker = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.tap(practicePicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Monomino').last);
      await settle();
      final start = find.text(loc.gameStart);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await settle();
      final monomino = find.byType(PageGameSteamMonomino);
      final practice = tester.widget<PageGameSteamMonomino>(monomino);
      expect(practice.offline?.profile.account, account);
      expect(practice.gameId, startsWith('offline-practice:'));
      expect(find.byType(WidgetsOfflineGameLease), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(loc.gameExitRoundScore(0)), findsOneWidget);
      await tester.tap(find.text(loc.gameExitKeepPlaying));
      await tester.pumpAndSettle();
      expect(find.byType(PageGameSteamMonomino), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text(loc.gameExitLeave));
      await tester.pumpAndSettle();
      await settle();
      expect(find.byType(WidgetsOfflineGameLease), findsNothing);
      final categoryPicker = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(categoryPicker);
      await tester.tap(categoryPicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Translation').last);
      await settle();
      final gamePicker = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.tap(gamePicker);
      await tester.pumpAndSettle();
      await tester.tap(find.text(game).last);
      await settle();
      final management = find.text(loc.gameManagement);
      await tester.scrollUntilVisible(
        management.hitTestable(),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(management);
      await tester.pumpAndSettle();
      final manage = find.text(loc.myQuestions);
      await tester.ensureVisible(manage);
      final openQuestions = tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, loc.myQuestions),
          )
          .onPressed!;
      openQuestions();
      openQuestions();
      await settle();
      expect(
        find.byType(PageGameMyQuestions, skipOffstage: false),
        findsOneWidget,
      );
      final questionList = tester.widget<PageGameMyQuestions>(
        find.byType(PageGameMyQuestions),
      );
      expect(questionList.gameName, game);
      expect(questionList.initialLevel, 2);
      expect(questionList.service!.isOfflineQuestionManagement, isTrue);
      Navigator.of(tester.element(find.byType(PageGameMyQuestions))).pop();
      await settle();
      final add = find.descendant(
        of: find.byType(PageGameList),
        matching: find.text(loc.addQuestion),
      );
      await tester.scrollUntilVisible(
        add.hitTestable(),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(add);
      await settle();
      final create = tester.widget<PageGameQuestionCreate>(
        find.byType(PageGameQuestionCreate),
      );
      expect(create.gameName, game);
      expect(create.initialLevel, 2);
      expect(create.service!.isOfflineQuestionManagement, isTrue);

      final navigator = Navigator.of(
        tester.element(find.byType(PageGameQuestionCreate)),
      );
      final gameRoute = navigator.push<void>(
        MaterialPageRoute(
          builder: (_) => WidgetsOfflineGameLease(
            service: ServiceOfflineGame(access, access.active!),
            child: const Scaffold(body: Text('Protected game')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Protected game'), findsOneWidget);
      navigator.push<void>(
        DialogRoute(
          context: navigator.context,
          builder: (_) => const AlertDialog(content: Text('Sign in')),
        ),
      );
      await tester.pumpAndSettle();
      access.lock();
      await tester.pumpAndSettle();
      await gameRoute;
      expect(
        find.byType(PageGameQuestionCreate, skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Protected game', skipOffstage: false), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
    },
  );
}
