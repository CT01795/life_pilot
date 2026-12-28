import 'package:life_pilot/game/widgets_question_notebook.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/game/widgets_my_game_question_card.dart';
import 'package:life_pilot/game/social/controller_game_social_questions.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/game/widgets_question_management_navigation.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/game/social/page_game_social_question_create.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/game/widgets_game_question_usage.dart';
import 'package:provider/provider.dart';

class PageGameSocialQuestions extends StatefulWidget {
  const PageGameSocialQuestions({
    super.key,
    this.service,
    this.adminBank = false,
    this.initialLevel = 1,
  });

  final ServiceGame? service;
  final bool adminBank;
  final int initialLevel;

  @override
  State<PageGameSocialQuestions> createState() => _PageState();
}

class _PageState extends State<PageGameSocialQuestions> {
  late final ControllerGameSocialQuestions _controller;
  final _usageRefresh = ControllerGameQuestionUsageRefresh();
  final _searchController = TextEditingController();
  String get _appliedKeyword => _controller.appliedKeyword;
  List<MySocialQuestion> get _questions => _controller.questions;
  List<String> get _categories => _controller.categories;
  bool get _loading => _controller.isLoading;
  bool get _loaded => _controller.hasLoaded;
  bool get _loadError => _controller.hasError;
  String? get _selectedCategory => _controller.selectedCategory;
  QuestionStatusFilter get _status => _controller.status;

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _controller = ControllerGameSocialQuestions(
      service: widget.service ?? ServiceGame(),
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

  Future<void> _load({
    bool append = false,
    bool refreshCategories = false,
  }) async {
    await _controller.load(
      append: append,
      refreshCategories: refreshCategories,
    );
  }

  Future<void> _edit(MySocialQuestion question) async {
    final changed = await openGameQuestionRoute(
      context,
      scope: questionManagementScope(context, widget.service),
      child: PageGameSocialQuestionCreate(
        existingQuestion: question,
        initialLevel: widget.initialLevel,
        service: widget.service,
      ),
    );
    if (mounted && changed == true) {
      await _controller.refreshAfterEditor();
    }
  }

  Future<void> _add() async {
    final createPage = PageGameSocialQuestionCreate(
      initialTitle: _appliedKeyword,
      service: widget.service,
      initialCategory: _selectedCategory,
      initialLevel: widget.initialLevel,
    );
    final added = await openGameQuestionRoute(
      context,
      scope: questionManagementScope(context, widget.service),
      child: createPage,
    );
    if (added == true && mounted) {
      await _controller.refreshAfterEditor();
    }
  }

  Future<void> _toggle(MySocialQuestion question) async {
    if (!mounted ||
        questionManagementScope(context, widget.service)?.isCurrent() ==
            false) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final nextValue = !question.isActive;
    try {
      if (!await _controller.setQuestionActive(question.id, nextValue)) return;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nextValue ? loc.questionReactivated : loc.questionDeactivated,
          ),
        ),
      );
    } catch (error, stackTrace) {
      logger.e(
        'Update Social status failed',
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

  Future<void> _delete(MySocialQuestion question) async {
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
        'Delete Social question failed',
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

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final questions = _controller.hasCurrentResults
        ? _questions
        : const <MySocialQuestion>[];
    return GameQuestionNotebook(
      gameName: loc.socialTitle,
      initialLevel: widget.initialLevel,
      adminBank: widget.adminBank,
      search: _searchController,
      groups: _categories,
      group: _selectedCategory,
      status: _status,
      filtered:
          _appliedKeyword.isNotEmpty ||
          _selectedCategory != null ||
          _status != QuestionStatusFilter.all,
      loading: _loading,
      loaded: _loaded,
      failed: _loadError,
      refreshFailed: _controller.refreshFailed,
      paging: _controller.paging,
      count: questions.length,
      itemBuilder: (_, index) => _card(questions[index], loc),
      onSearch: (value) {
        _controller.applySearch(value);
        _load();
      },
      onGroup: (value) {
        _controller.selectCategory(value);
        _load();
      },
      onStatus: (value) {
        _controller.selectStatus(value);
        _load();
      },
      onAdd: _add,
      onRefresh: () => _load(refreshCategories: true),
      onRetry: _load,
      onNextPage: () => _load(append: true),
      usage: WidgetsGameQuestionUsage(
        service: widget.service,
        refresh: _usageRefresh,
      ),
    );
  }

  Widget _card(MySocialQuestion question, AppLocalizations loc) {
    return WidgetsMyGameQuestionCard(
      key: ValueKey(question.id),
      id: question.id,
      title: question.title,
      group: question.category,
      summary: question.scene,
      active: question.isActive,
      enabled: !_loading,
      busy: _controller.isBusy(question.id),
      details: (_) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.scene),
          if (question.choices.isNotEmpty) Text(loc.answerOptions),
          for (final choice in question.choices)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(choice.text),
              subtitle: choice.feedback.isEmpty ? null : Text(choice.feedback),
              trailing: choice.isBest
                  ? Icon(
                      Icons.check_circle_outline,
                      semanticLabel: loc.correctAnswer,
                    )
                  : null,
            ),
        ],
      ),
      edit: () => _edit(question),
      toggle: () => _toggle(question),
      delete: () => _delete(question),
    );
  }
}
