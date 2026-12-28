import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_pilot/game/page_game_my_questions.dart';
import 'package:life_pilot/game/page_game_question_create.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/widgets_game_question_editor.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/social/page_game_social_question_create.dart';
import 'package:life_pilot/game/social/page_game_social_questions.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'question search applies only after submit and combines category',
    (tester) async {
      final service = _FakeGameService(groups: const ['grammar']);
      await tester.pumpWidget(
        _app(
          PageGameMyQuestions(
            gameName: 'English RPG Adventure',
            initialLevel: 4,
            service: service,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'We are young');
      await tester.pump();
      expect(service.lastKeyword, '');

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(service.lastKeyword, 'We are young');

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('grammar').last);
      await tester.pumpAndSettle();

      expect(service.lastKeyword, 'We are young');
      expect(service.lastGroup, 'grammar');
      expect(find.text('新增題目'), findsOneWidget);
    },
  );

  testWidgets('successful question creation reloads with carried filters', (
    tester,
  ) async {
    final service = _FakeGameService(groups: const ['grammar']);
    final loc = lookupAppLocalizations(const Locale('zh'));
    _roomForForm(tester);
    await tester.pumpWidget(
      _app(
        PageGameMyQuestions(
          gameName: 'English RPG Adventure',
          initialLevel: 4,
          service: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'We are young');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('grammar').last);
    await tester.pumpAndSettle();
    final callsBeforeAdd = service.questionPageCalls;

    await tester.tap(find.text('新增題目'));
    await tester.pumpAndSettle();
    final form = tester.widget<PageGameQuestionCreate>(
      find.byType(PageGameQuestionCreate),
    );
    expect(form.initialQuestion, 'We are young');
    expect(form.initialGroup, 'grammar');
    expect(form.initialLevel, 4);
    final preview = find.byType(GameQuestionDraftPreview);
    expect(
      find.descendant(of: preview, matching: find.text('We are young')),
      findsOneWidget,
    );
    final readsBeforePreview = (service.groupReads, service.hintReads);
    final answer = find.widgetWithText(TextFormField, loc.correctAnswer);
    final save = find.widgetWithText(FilledButton, loc.save);
    await tester.enterText(answer, 'does');
    await tester.enterText(
      find.widgetWithText(TextFormField, loc.answerOptions),
      'are, is',
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text(loc.grammarAnswerMustAppear), findsOneWidget);
    expect(tester.widget<TextFormField>(answer).controller!.text, 'does');
    expect(service.savedGrammar, isNull);
    await tester.enterText(answer, 'are');
    await tester.enterText(
      find.widgetWithText(TextFormField, loc.answerOptions),
      'are, is',
    );
    await tester.pump();
    expect(
      find.descendant(of: preview, matching: find.text('We ______ young')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextFormField>(
            find.widgetWithText(TextFormField, loc.completedGrammarQuestion),
          )
          .controller!
          .text,
      'We are young',
    );
    expect((service.groupReads, service.hintReads), readsBeforePreview);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(service.savedGrammar, (answer: 'are', group: 'grammar', level: 4));
    expect(service.questionPageCalls, greaterThan(callsBeforeAdd));
  });

  testWidgets('Social search applies only after submit and combines category', (
    tester,
  ) async {
    final service = _FakeGameService(categories: const ['friendship']);
    await tester.pumpWidget(_app(PageGameSocialQuestions(service: service)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '朋友吵架');
    await tester.pump();
    expect(service.lastSocialKeyword, '');

    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('friendship').last);
    await tester.pumpAndSettle();

    expect(service.lastSocialKeyword, '朋友吵架');
    expect(service.lastCategory, 'friendship');
    expect(find.text('新增題目'), findsOneWidget);
  });

  testWidgets('successful Social creation reloads with carried filters', (
    tester,
  ) async {
    final service = _FakeGameService(categories: const ['friendship']);
    final loc = lookupAppLocalizations(const Locale('zh'));
    _roomForForm(tester);
    await tester.pumpWidget(
      _app(PageGameSocialQuestions(service: service, initialLevel: 3)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '朋友吵架');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('friendship').last);
    await tester.pumpAndSettle();
    final callsBeforeAdd = service.socialPageCalls;

    await tester.tap(find.text('新增題目'));
    await tester.pumpAndSettle();
    final form = tester.widget<PageGameSocialQuestionCreate>(
      find.byType(PageGameSocialQuestionCreate),
    );
    expect(form.initialTitle, '朋友吵架');
    expect(form.initialCategory, 'friendship');
    expect(form.initialLevel, 3);
    expect(
      find.descendant(
        of: find.byType(GameQuestionDraftPreview),
        matching: find.text('朋友吵架'),
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, loc.description),
      '和朋友討論',
    );
    for (var i = 1; i <= 3; i++) {
      await tester.enterText(
        find.widgetWithText(TextFormField, '${loc.answerOptions} $i'),
        '選項 $i',
      );
    }
    await tester.tap(find.text(loc.questionEditorOptionalFeedback));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, '${loc.feedback} 1'),
      '先聽對方說',
    );
    await tester.tap(find.text(loc.questionEditorOptionalFeedback));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, loc.save));
    await tester.pumpAndSettle();
    expect(service.savedSocial, (
      title: '朋友吵架',
      category: 'friendship',
      level: 3,
    ));
    expect(service.socialPageCalls, greaterThan(callsBeforeAdd));
    expect(service.savedSocialChoices!.first['feedback'], '先聽對方說');
  });
}

void _roomForForm(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(900, 2100);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _app(Widget home) => ChangeNotifierProvider<ControllerAuth>(
  create: (_) => _FakeControllerAuth(),
  child: MaterialApp(
    locale: const Locale('zh'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ),
);

class _FakeGameService extends ServiceGame {
  _FakeGameService({this.groups = const [], this.categories = const []});

  final List<String> groups;
  final List<String> categories;
  String? lastKeyword;
  String? lastGroup;
  String? lastSocialKeyword;
  String? lastCategory;
  int questionPageCalls = 0;
  int socialPageCalls = 0;
  int groupReads = 0;
  int hintReads = 0;
  ({String answer, String group, int level})? savedGrammar;
  ({String title, String category, int level})? savedSocial;
  List<Map<String, dynamic>>? savedSocialChoices;

  @override
  bool get canManageAdminQuestionBank => false;

  @override
  Future<List<String>> fetchMyQuestionGroups({required String gameName}) async {
    groupReads++;
    return groups;
  }

  @override
  Future<GameQuestionHint?> fetchAdminQuestionHint({
    required String gameName,
    required String group,
  }) async {
    hintReads++;
    return null;
  }

  @override
  Future<void> addGrammarQuestion({
    required String question,
    required String answer,
    required String group,
    required int level,
    required List<String> options,
  }) async {
    savedGrammar = (answer: answer, group: group, level: level);
  }

  @override
  Future<void> addSocialQuestion({
    required String title,
    required String scene,
    required String category,
    required int level,
    required List<Map<String, dynamic>> choices,
  }) async {
    savedSocial = (title: title, category: category, level: level);
    savedSocialChoices = choices;
  }

  @override
  Future<MyGameQuestionPage> fetchMyQuestions({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    questionPageCalls++;
    lastKeyword = keyword;
    lastGroup = group;
    return const MyGameQuestionPage(questions: [], totalCount: 0);
  }

  Future<List<String>> fetchMyQuestionGroupsForManagement({
    required String gameName,
  }) async => groups;

  @override
  Future<MyGameQuestionManagementPage> fetchMyQuestionManagementPage({
    required String gameName,
    String keyword = '',
    String? group,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async => MyGameQuestionManagementPage(
    page: await fetchMyQuestions(
      gameName: gameName,
      keyword: keyword,
      group: group,
      status: status,
      offset: offset,
      limit: limit,
    ),
    groups: groups,
  );

  @override
  Future<MySocialQuestionPage> fetchMySocialQuestions({
    String keyword = '',
    String? category,
    String status = 'all',
    int offset = 0,
    int limit = 20,
  }) async {
    socialPageCalls++;
    lastSocialKeyword = keyword;
    lastCategory = category;
    return const MySocialQuestionPage(questions: [], totalCount: 0);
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

  Future<List<String>> fetchMySocialQuestionCategories() async => categories;
}

class _FakeControllerAuth extends ControllerAuth {
  @override
  bool get isSysAdmin => false;
}
