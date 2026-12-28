import 'package:life_pilot/game/widgets_question_notebook.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_my_game_question_card.dart';
import 'package:life_pilot/game/controller_game_my_questions.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_question_management_navigation.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/game/page_game_question_create.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/game/widgets_game_question_usage.dart';
import 'package:provider/provider.dart';

class PageGameMyQuestions extends StatefulWidget {
  const PageGameMyQuestions({
    super.key,
    required this.gameName,
    required this.initialLevel,
    this.service,
    this.adminBank = false,
    this.displayGameName,
  });

  final String gameName;
  final int initialLevel;
  final ServiceGame? service;
  final bool adminBank;
  final String? displayGameName;

  @override
  State<PageGameMyQuestions> createState() => _PageGameMyQuestionsState();
}

class _PageGameMyQuestionsState extends State<PageGameMyQuestions> {
  late final ControllerGameMyQuestions _controller;
  final _usageRefresh = ControllerGameQuestionUsageRefresh();
  final TextEditingController _searchController = TextEditingController();

  List<MyGameQuestion> get _questions => _controller.questions;
  List<String> get _groups => _controller.groups;
  bool get _isLoading => _controller.isLoading;
  bool get _hasLoaded => _controller.hasLoaded;
  bool get _hasError => _controller.hasError;
  String get _appliedKeyword => _controller.appliedKeyword;
  String? get _selectedGroup => _controller.selectedGroup;
  QuestionStatusFilter get _statusFilter => _controller.statusFilter;

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _controller = ControllerGameMyQuestions(
      service: widget.service ?? ServiceGame(),
      gameName: widget.gameName,
    )..addListener(_onControllerChanged);
    _load();
  }

  @override
  void dispose() {
    _usageRefresh.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false, bool refreshGroups = true}) async {
    await _controller.load(append: append, refreshGroups: refreshGroups);
  }

  Future<void> _delete(MyGameQuestion question) async {
    if (!mounted) return;
    final loc = AppLocalizations.of(context)!;
    final scope = questionManagementScope(context, widget.service);
    bool current() => mounted && scope?.isCurrent() != false;
    final confirmed =
        await showProtectedDialog<bool>(
          context: context,
          scope: scope,
          builder: (dialogContext) => AlertDialog(
            content: Text(loc.confirmDelete),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(loc.delete),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !current()) return;

    try {
      if (!await _controller.deleteQuestion(question.id)) return;
      if (!current()) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.questionDeleted)));
      _usageRefresh.afterDeletion(
        context.read<ControllerAuth?>(),
        widget.service,
        isCurrent: current,
      );
    } catch (error, stackTrace) {
      logger.e(
        'Delete game question failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (current()) {
        final message = error is GameQuestionHasAnswersException
            ? loc.questionHasAnswersDeleteBlocked
            : loc.deleteError;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _edit(MyGameQuestion question) async {
    final updated = await openGameQuestionRoute(
      context,
      scope: questionManagementScope(context, widget.service),
      child: PageGameQuestionCreate(
        gameName: widget.gameName,
        displayGameName: widget.displayGameName,
        initialLevel: question.level,
        existingQuestion: question,
        service: widget.service,
      ),
    );
    if (updated == true && mounted) await _controller.refreshAfterEditor();
  }

  Future<void> _add() async {
    final createPage = PageGameQuestionCreate(
      gameName: widget.gameName,
      displayGameName: widget.displayGameName,
      initialLevel: widget.initialLevel,
      initialQuestion: _appliedKeyword,
      service: widget.service,
      initialGroup: _selectedGroup,
    );
    final added = await openGameQuestionRoute(
      context,
      scope: questionManagementScope(context, widget.service),
      child: createPage,
    );
    if (added == true && mounted) await _controller.refreshAfterEditor();
  }

  Future<void> _setActive(MyGameQuestion question, bool isActive) async {
    if (!mounted ||
        questionManagementScope(context, widget.service)?.isCurrent() ==
            false) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    try {
      if (!await _controller.setQuestionActive(question.id, isActive)) return;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive ? loc.questionReactivated : loc.questionDeactivated,
          ),
        ),
      );
    } catch (error, stackTrace) {
      logger.e(
        'Update game question status failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.questionStatusUpdateFailed)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final questions = _controller.hasCurrentResults
        ? _questions
        : const <MyGameQuestion>[];
    return GameQuestionNotebook(
      gameName: widget.displayGameName ?? widget.gameName,
      bankGameName: widget.gameName,
      initialLevel: widget.initialLevel,
      adminBank: widget.adminBank,
      search: _searchController,
      groups: _groups,
      group: _selectedGroup,
      status: _statusFilter,
      filtered:
          _appliedKeyword.isNotEmpty ||
          _selectedGroup != null ||
          _statusFilter != QuestionStatusFilter.all,
      loading: _isLoading,
      loaded: _hasLoaded,
      failed: _hasError,
      refreshFailed: _controller.refreshFailed,
      paging: _controller.paging,
      count: questions.length,
      itemBuilder: (_, index) => _card(questions[index], loc),
      onSearch: (value) {
        _controller.applySearch(value);
        _load(refreshGroups: false);
      },
      onGroup: (value) {
        _controller.selectGroup(value);
        _load(refreshGroups: false);
      },
      onStatus: (value) {
        _controller.selectStatus(value);
        _load(refreshGroups: false);
      },
      onAdd: _add,
      onRefresh: _load,
      onRetry: () => _load(refreshGroups: false),
      onNextPage: () => _load(append: true),
      usage: WidgetsGameQuestionUsage(
        service: widget.service,
        refresh: _usageRefresh,
      ),
    );
  }

  Widget _card(MyGameQuestion question, AppLocalizations loc) {
    return WidgetsMyGameQuestionCard(
      key: ValueKey(question.id),
      id: question.id,
      title: question.question,
      group: question.group,
      level: question.level,
      active: question.isActive,
      enabled: !_isLoading,
      busy: _controller.isBusy(question.id),
      details: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${loc.correctAnswer}: ${question.answer}'),
          if (question.options?.isNotEmpty == true)
            Text('${loc.answerOptions}: ${question.options}'),
        ],
      ),
      edit: () => _edit(question),
      toggle: () => _setActive(question, !question.isActive),
      delete: () => _delete(question),
    );
  }
}
