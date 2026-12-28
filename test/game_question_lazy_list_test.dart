import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_my_questions.dart';
import 'package:life_pilot/game/page_game_my_questions.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/social/page_game_social_questions.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'editor refresh keeps the loaded window with one management read',
    () async {
      final service = _PagedQuestions();
      final c = ControllerGameMyQuestions(
        service: service,
        gameName: 'Speaking',
      );
      addTearDown(c.dispose);
      await c.load();
      c.selectGroup('grammar');
      await c.load();
      await c.load(append: true);
      expect(c.questions, hasLength(40));
      final previousReads = service.offsets.length;
      expect(await c.refreshAfterEditor(), isTrue);
      expect(c.selectedGroup, 'grammar');
      expect(c.questions, hasLength(40));
      expect(service.offsets.length, previousReads + 1);
      expect(service.offsets.last, 0);
    },
  );

  testWidgets(
    'answers expand from the loaded row and filters distinguish empty results',
    (tester) async {
      final service = _PagedQuestions();
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      expect(find.text(loc.questionNotebookLevel(1)), findsOneWidget);
      expect(find.text(loc.myQuestionBank), findsOneWidget);
      expect(find.text('${loc.correctAnswer}: Answer'), findsNothing);
      final text = find.text('Question0');
      await tester.scrollUntilVisible(
        text.hitTestable(),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(text);
      await tester.pumpAndSettle();
      expect(find.text('${loc.correctAnswer}: Answer'), findsOneWidget);
      expect(service.offsets, [0]);
      await tester.scrollUntilVisible(
        find.byType(TextField).hitTestable(),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(find.byType(TextField), 'unmatched');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text(loc.questionNotebookNoMatches), findsOneWidget);
      expect(find.text(loc.noMyQuestions), findsNothing);
      expect(service.offsets, [0, 0]);
    },
  );

  testWidgets(
    'append error keeps the loaded cards and retries the same offset',
    (tester) async {
      final service = _PagedQuestions()..failNextPage = true;
      final loc = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      final more = find.text(loc.clickHereToSeeMore);
      await tester.scrollUntilVisible(
        more.hitTestable(),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final offset = scroll.pixels;
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text(loc.questionNotebookAppendFailed), findsOneWidget);
      expect(find.text('Question19'), findsOneWidget);
      expect(scroll.pixels, closeTo(offset, 1));
      final retry = find.text(loc.retry);
      await tester.ensureVisible(retry);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(service.offsets, [0, 20, 20]);
      expect(find.text(loc.questionNotebookAppendFailed), findsNothing);
    },
  );

  testWidgets(
    'Social cards are lazy and next page uses a single scroll surface',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _PagedSocialQuestions();
      await tester.pumpWidget(
        ChangeNotifierProvider<ControllerAuth>(
          create: (_) => _TestAuth(),
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: PageGameSocialQuestions(service: service),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Social19'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('See more...').hitTestable(),
        350,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );
      await tester.tap(find.text('See more...'));
      await tester.pumpAndSettle();
      expect(service.offsets, [0, 20]);
      expect(service.categoryCalls, 1);
      await tester.scrollUntilVisible(
        find.text('Social39'),
        350,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );
      await tester.pumpAndSettle();
      expect(find.text('Social39'), findsOneWidget);
      expect(find.text('See more...'), findsNothing);
      expect(find.byType(Scrollable), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('long question lists build offscreen cards only when scrolled', (
    tester,
  ) async {
    final service = _PagedQuestions();
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(find.text('Question19'), findsNothing);
    expect(service.offsets, [0]);
    await tester.scrollUntilVisible(
      find.text('Question19'),
      350,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 30,
    );
    await tester.pumpAndSettle();
    expect(find.text('Question19'), findsOneWidget);
    expect(find.text('Question0'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'phone list supports loading more and retains one scroll surface',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _PagedQuestions();
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('See more...').hitTestable(),
        350,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );
      await tester.tap(find.text('See more...'));
      await tester.pumpAndSettle();
      expect(service.offsets, [0, 20]);
      expect(service.groupCalls, 1);
      expect(service.managementCalls, 1);
      await tester.scrollUntilVisible(
        find.text('Question39'),
        350,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 30,
      );
      await tester.pumpAndSettle();
      expect(find.text('Question39'), findsOneWidget);
      expect(find.text('See more...'), findsNothing);
      expect(find.byType(Scrollable), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _app(ServiceGame service) => ChangeNotifierProvider<ControllerAuth>(
  create: (_) => _TestAuth(),
  child: MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: PageGameMyQuestions(
      gameName: 'Speaking',
      initialLevel: 1,
      service: service,
    ),
  ),
);

class _TestAuth extends ControllerAuth {
  @override
  bool get isSysAdmin => false;
}

class _PagedQuestions extends ServiceGame {
  final offsets = <int>[];
  int groupCalls = 0;
  int managementCalls = 0;
  bool failNextPage = false;

  @override
  Future<MyGameQuestionPage> fetchMyQuestions({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    offsets.add(offset);
    if (offset > 0 && failNextPage) {
      failNextPage = false;
      throw StateError('next page failed');
    }
    if (keyword == 'unmatched') {
      return const MyGameQuestionPage(
        questions: [],
        totalCount: 0,
        hasMore: false,
      );
    }
    return MyGameQuestionPage(
      questions: List.generate(
        limit,
        (index) => MyGameQuestion(
          id: '${offset + index}',
          question: 'Question${offset + index}',
          answer: 'Answer',
          group: 'grammar',
          level: 1,
          isActive: true,
        ),
      ),
      // Emulates a cloud RPC that does not provide an exact total count.
      totalCount: 20,
      hasMore: offset + limit < 40,
    );
  }

  Future<List<String>> fetchMyQuestionGroupsForManagement({
    required String gameName,
  }) async {
    groupCalls++;
    return ['grammar'];
  }

  @override
  Future<MyGameQuestionManagementPage> fetchMyQuestionManagementPage({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    managementCalls++;
    return MyGameQuestionManagementPage(
      page: await fetchMyQuestions(
        gameName: gameName,
        keyword: keyword,
        group: group,
        status: status,
        offset: offset,
        limit: limit,
      ),
      groups: await fetchMyQuestionGroupsForManagement(gameName: gameName),
    );
  }
}

class _PagedSocialQuestions extends ServiceGame {
  final offsets = <int>[];
  int categoryCalls = 0;
  @override
  Future<MySocialQuestionPage> fetchMySocialQuestions({
    String keyword = '',
    String? category,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    offsets.add(offset);
    return MySocialQuestionPage(
      questions: List.generate(
        limit,
        (index) => MySocialQuestion(
          id: '${offset + index}',
          title: 'Social${offset + index}',
          scene: 'Scene',
          category: 'friends',
          isActive: true,
          choices: const [],
        ),
      ),
      totalCount: 40,
      hasMore: offset + limit < 40,
    );
  }

  @override
  Future<MySocialQuestionManagementPage> fetchMySocialQuestionManagementPage({
    String keyword = '',
    String? category,
    String status = 'all',
    int limit = 20,
  }) async {
    final results = await Future.wait<Object>([
      Future<MySocialQuestionPage>.sync(
        () => fetchMySocialQuestions(
          keyword: keyword,
          category: category,
          status: status,
          limit: limit,
        ),
      ),
      Future<List<String>>.sync(fetchMySocialQuestionCategories),
    ], eagerError: true);
    return (
      page: results[0] as MySocialQuestionPage,
      categories: results[1] as List<String>,
    );
  }

  Future<List<String>> fetchMySocialQuestionCategories() async {
    categoryCalls++;
    return ['friends'];
  }
}
