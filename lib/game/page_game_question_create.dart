import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/game/game_question_authoring_rules.dart';
import 'package:life_pilot/game/game_question_source_rules.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_editor.dart';
import 'package:life_pilot/game/model_game_question_draft.dart';
import 'package:life_pilot/game/widgets_game_question_editor.dart';
import 'package:life_pilot/game/widgets_question_management_navigation.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/game/widgets_game_question_usage.dart';
import 'package:provider/provider.dart';

class PageGameQuestionCreate extends StatefulWidget {
  const PageGameQuestionCreate({
    super.key,
    required this.gameName,
    required this.initialLevel,
    this.existingQuestion,
    this.service,
    this.initialQuestion,
    this.initialGroup,
    this.displayGameName,
  });

  final String gameName;
  final int initialLevel;
  final ServiceGame? service;
  final MyGameQuestion? existingQuestion;
  final String? initialQuestion;
  final String? initialGroup;
  final String? displayGameName;

  @override
  State<PageGameQuestionCreate> createState() => _PageGameQuestionCreateState();
}

class _PageGameQuestionCreateState extends State<PageGameQuestionCreate> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  final _groupController = TextEditingController();
  final _customGroupLevelController = TextEditingController();
  final _optionsController = TextEditingController();
  late final _service = widget.service ?? ServiceGame();
  late final _editor = ControllerGameQuestionEditor(_service);
  final _answerField = GlobalKey();
  bool _duplicate = false;

  late int _level;
  late final GameQuestionKind _kind;
  late final List<String> _fixedGroups;
  final List<String> _availableGroups = [];
  String? _selectedGroup;
  bool _useCustomGroup = false;
  String _customGroupBase = '';
  bool _isSaving = false;
  GameQuestionHint? _questionHint;
  bool _isLoadingHint = false;
  int _hintRequestId = 0;
  bool _canPop = false;
  bool _isConfirmingExit = false;
  late final String _initialQuestion;
  late final String _initialAnswer;
  late final String _initialGroup;
  late final String _initialOptions;
  late final int _initialLevel;

  bool get _usesPluralGrammarTemplate {
    if (_kind != GameQuestionKind.grammar) return false;
    final group = (_selectedGroup ?? _groupController.text).toLowerCase();
    return group.contains('plural') ||
        (widget.existingQuestion?.question.contains('<--> many') ?? false);
  }

  bool get _allowsNumberedCustomGroup =>
      GameQuestionAuthoringRules.isNumberedLanguageGame(widget.gameName);

  bool get _allowsCustomGroup =>
      GameQuestionAuthoringRules.canCreateCustomGroup(
        isAdmin: _service.canManageAdminQuestionBank,
        gameName: widget.gameName,
      );

  String _groupWithoutLevel(String group) =>
      GameQuestionAuthoringRules.groupWithoutLevel(group);

  int _levelFromGroup(String group) =>
      GameQuestionAuthoringRules.levelFromGroup(group);

  String get _resolvedGroup {
    if (!_useCustomGroup) return _selectedGroup?.trim() ?? '';
    if (!_allowsNumberedCustomGroup) return _groupController.text.trim();
    return GameQuestionAuthoringRules.numberedGroup(
      base: _customGroupBase,
      suffix: _customGroupLevelController.text,
    );
  }

  @override
  void initState() {
    super.initState();
    _level = widget.initialLevel.clamp(1, 30);
    final name = widget.gameName.toLowerCase();
    if (name == 'english rpg adventure') {
      _kind = GameQuestionKind.grammar;
    } else if (name == 'speaking') {
      _kind = GameQuestionKind.speaking;
    } else if (name == 'word and sentence builder') {
      _kind = GameQuestionKind.sentence;
    } else {
      _kind = GameQuestionKind.translation;
    }

    if (name == 'word searching') {
      _fixedGroups = const ['英翻中Word'];
    } else if (GameQuestionSourceRules.isJapaneseTranslation(widget.gameName)) {
      _fixedGroups = const ['日翻中句子', '日翻中句子4', '日翻中句子7'];
    } else if (GameQuestionSourceRules.isKoreanTranslation(widget.gameName)) {
      _fixedGroups = const ['韓翻中句子', '韓翻中句子4', '韓翻中英句子', '韓翻中英句子4'];
    } else if (_kind == GameQuestionKind.translation) {
      _fixedGroups = const [
        '中翻英Word',
        '英翻中Word',
        'English sentences',
        'English sentences reverse',
      ];
    } else {
      _fixedGroups = const [];
    }
    _availableGroups.addAll(_fixedGroups);
    if (_availableGroups.isNotEmpty) _selectedGroup = _availableGroups.first;
    final initialGroup = widget.initialGroup?.trim() ?? '';
    if (initialGroup.isNotEmpty) {
      if (!_availableGroups.contains(initialGroup)) {
        _availableGroups.add(initialGroup);
      }
      _selectedGroup = initialGroup;
      if (_allowsNumberedCustomGroup) {
        _level = _levelFromGroup(initialGroup);
      }
    }
    _questionController.text = widget.initialQuestion?.trim() ?? '';
    _customGroupBase = _selectedGroup == null
        ? ''
        : _groupWithoutLevel(_selectedGroup!);

    final existing = widget.existingQuestion;
    if (existing != null) {
      _level = existing.level.clamp(1, 30);
      if (_kind == GameQuestionKind.grammar) {
        _questionController.text = existing.question
            .split(RegExp(r'\s*(?:<-->|↔)\s*'))
            .first
            .trim();
      } else if (_kind != GameQuestionKind.sentence) {
        _questionController.text = existing.question;
      }
      _answerController.text = existing.answer;
      if (_kind == GameQuestionKind.grammar) {
        if (existing.question.contains('<--> many')) {
          _questionController.text = existing.question
              .split('<--> many')
              .first
              .trim();
        } else {
          _questionController.text = existing.question.replaceFirst(
            RegExp(r'_{2,}'),
            existing.answer,
          );
        }
      }
      _groupController.text = existing.group;
      _optionsController.text = (existing.options ?? '').split('_').join(', ');
      if (!_availableGroups.contains(existing.group)) {
        _availableGroups.add(existing.group);
      }
      _selectedGroup = existing.group;
      if (_allowsNumberedCustomGroup) {
        _level = _levelFromGroup(existing.group);
      }
    }
    _initialQuestion = _questionController.text;
    _initialAnswer = _answerController.text;
    _initialGroup = _selectedGroup ?? _groupController.text;
    _initialOptions = _optionsController.text;
    _initialLevel = _level;
    _loadGroups();
  }

  Future<void> _loadGroups() async {
    try {
      final groups = await _service.fetchMyQuestionGroups(
        gameName: widget.gameName,
      );
      if (!mounted) return;
      setState(() {
        for (final group in groups) {
          if (!_availableGroups.contains(group)) _availableGroups.add(group);
        }
        _availableGroups.sort();
        _selectedGroup ??= _availableGroups.isEmpty
            ? null
            : _availableGroups.first;
      });
      if (widget.existingQuestion == null && _selectedGroup != null) {
        await _loadQuestionHint(_selectedGroup!);
      }
    } catch (_) {
      // The form can still use its built-in categories if loading fails.
    }
  }

  Future<void> _loadQuestionHint(String group) async {
    if (widget.existingQuestion != null) return;
    final requestId = ++_hintRequestId;
    setState(() {
      _isLoadingHint = true;
      _questionHint = null;
    });
    try {
      final hint = await _service.fetchAdminQuestionHint(
        gameName: widget.gameName,
        group: group,
      );
      if (!mounted || requestId != _hintRequestId) return;
      setState(() => _questionHint = hint);
    } catch (_) {
      if (mounted && requestId == _hintRequestId) {
        setState(() => _questionHint = null);
      }
    } finally {
      if (mounted && requestId == _hintRequestId) {
        setState(() => _isLoadingHint = false);
      }
    }
  }

  String get _displayHintQuestion {
    final hint = _questionHint;
    if (hint == null) return '';
    if (_kind == GameQuestionKind.sentence ||
        _kind == GameQuestionKind.speaking) {
      return hint.answer;
    }
    if (_kind == GameQuestionKind.grammar) {
      return GameQuestionAuthoringRules.grammarHint(
        question: hint.question,
        answer: hint.answer,
        isPlural: _usesPluralGrammarTemplate,
      );
    }
    return hint.question;
  }

  bool get _showQuestionHint =>
      widget.existingQuestion == null && _questionHint != null;

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    _groupController.dispose();
    _customGroupLevelController.dispose();
    _optionsController.dispose();
    super.dispose();
  }

  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppLocalizations.of(context)!.requiredField;
    }
    return null;
  }

  String _creationHelp(AppLocalizations loc) {
    final name = widget.gameName.toLowerCase();
    if (_kind == GameQuestionKind.grammar) {
      return loc.grammarQuestionHelp;
    }
    if (_kind == GameQuestionKind.sentence) {
      return loc.sentenceQuestionHelp;
    }
    if (_kind == GameQuestionKind.speaking) {
      return loc.speakingQuestionHelp;
    }
    if (name == 'word searching') {
      return loc.wordSearchQuestionHelp;
    }
    if (GameQuestionSourceRules.isJapaneseTranslation(widget.gameName)) {
      return loc.japaneseTranslationQuestionHelp;
    }
    if (GameQuestionSourceRules.isKoreanTranslation(widget.gameName)) {
      return loc.koreanTranslationQuestionHelp;
    }
    return loc.translationQuestionHelp;
  }

  bool get _hasUnsavedChanges {
    return _questionController.text != _initialQuestion ||
        _answerController.text != _initialAnswer ||
        (_selectedGroup ?? _groupController.text) != _initialGroup ||
        _customGroupLevelController.text.isNotEmpty ||
        _optionsController.text != _initialOptions ||
        _level != _initialLevel;
  }

  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop || _isConfirmingExit || _isSaving) return;
    if (result == true || !_hasUnsavedChanges) {
      _allowPop(result);
      return;
    }

    _isConfirmingExit = true;
    final loc = AppLocalizations.of(context)!;
    final discard =
        await showProtectedDialog<bool>(
          context: context,
          scope: questionManagementScope(context, _service),
          builder: (dialogContext) => AlertDialog(
            content: Text(loc.unsavedChangesPrompt),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(loc.confirm),
              ),
            ],
          ),
        ) ??
        false;
    _isConfirmingExit = false;
    if (mounted && discard) _allowPop(result);
  }

  void _allowPop(Object? result) {
    if (!mounted) return;
    setState(() => _canPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context, result);
      }
    });
  }

  void _clearDuplicate(String _) {
    if (_duplicate) setState(() => _duplicate = false);
  }

  int get _draftLevel =>
      _allowsNumberedCustomGroup ? _levelFromGroup(_resolvedGroup) : _level;

  GameQuestionDraft get _draft => GameQuestionDraft(
    kind: _kind,
    questionText: _questionController.text,
    answerText: _answerController.text,
    group: _resolvedGroup,
    level: _draftLevel,
    optionsText: _optionsController.text,
    isPlural: _usesPluralGrammarTemplate,
  );

  String? _validateAnswer(String? value) {
    final required = _required(value);
    if (required != null ||
        _kind != GameQuestionKind.grammar ||
        _questionController.text.trim().isEmpty) {
      return required;
    }
    final loc = AppLocalizations.of(context)!;
    final draft = _draft;
    if (!draft.isPlural && !draft.hasGrammarAnswer) {
      return loc.grammarAnswerMustAppear;
    }
    if (draft.isPlural && draft.grammarOptions.length < 2) {
      return loc.twoOptionsRequired;
    }
    return null;
  }

  String? _validateOptions(String? value) {
    final required = _required(value);
    if (required != null || _answerController.text.trim().isEmpty) {
      return required;
    }
    return _draft.grammarOptions.length < 2
        ? AppLocalizations.of(context)!.twoOptionsRequired
        : null;
  }

  Future<void> _save() async {
    if (_isSaving || !validateQuestionEditor(_formKey)) return;
    final scope = questionManagementScope(context, _service);
    bool current() => mounted && scope?.isCurrent() != false;
    if (!current()) return;
    FocusScope.of(context).unfocus();
    final loc = AppLocalizations.of(context)!;
    final auth = context.read<ControllerAuth?>();
    setState(() {
      _duplicate = false;
      _isSaving = true;
    });
    try {
      await _editor.saveQuestion(_draft, id: widget.existingQuestion?.id);
      if (!current()) return;
      if (widget.existingQuestion == null) {
        await _editor.refreshUsageAfterCreate(auth);
      }
      if (!current()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingQuestion == null
                ? loc.questionAdded
                : loc.questionUpdated,
          ),
        ),
      );
      _allowPop(true);
    } on DuplicateGameQuestionException {
      if (current()) {
        setState(() => _duplicate = true);
        if (_answerField.currentContext case final field?) {
          revealQuestionEditorField(field);
        }
      }
    } catch (error) {
      if (current()) {
        final message = subscriptionErrorMessage(loc, error);
        if (await showCloudQuotaGuidance(
          context,
          message: message,
          resource: cloudQuotaResource(error),
        )) {
          return;
        }
        if (!current()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message.isEmpty ? loc.unknownError : message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isSpeaking = _kind == GameQuestionKind.speaking;
    final local =
        _service.isOfflineQuestionManagement ||
        context.watch<ControllerAuth?>()?.storesNewDataLocally == true;
    return PopScope<Object?>(
      canPop: _canPop,
      onPopInvokedWithResult: _handlePop,
      child: GameQuestionEditor(
        title: widget.existingQuestion == null
            ? loc.addQuestion
            : loc.editQuestion,
        gameName: widget.displayGameName ?? widget.gameName,
        bankGameName: widget.gameName,
        levelLabel: '${loc.gameLevel} $_draftLevel',
        adminBank: !local && _service.canManageAdminQuestionBank,
        formKey: _formKey,
        saving: _isSaving,
        onSave: _save,
        fields: [
          if (!isSpeaking && _kind != GameQuestionKind.sentence)
            TextFormField(
              controller: _questionController,
              onChanged: _clearDuplicate,
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: _kind == GameQuestionKind.grammar
                    ? _usesPluralGrammarTemplate
                          ? loc.grammarBaseWord
                          : loc.completedGrammarQuestion
                    : loc.question,
                border: const OutlineInputBorder(),
              ),
              validator: _required,
            ),
          if (!isSpeaking && _kind != GameQuestionKind.sentence) Gaps.h16,
          TextFormField(
            key: _answerField,
            controller: _answerController,
            onChanged: _clearDuplicate,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: _kind == GameQuestionKind.sentence
                  ? loc.sentenceOrWord
                  : isSpeaking
                  ? loc.speakingText
                  : loc.correctAnswer,
              errorText: _duplicate ? loc.duplicateQuestion : null,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
            validator: _validateAnswer,
          ),
          Gaps.h16,
          DropdownButtonFormField<String>(
            key: ValueKey('$_selectedGroup-$_useCustomGroup'),
            initialValue: _useCustomGroup ? '__custom__' : _selectedGroup,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: loc.questionGroup,
              border: const OutlineInputBorder(),
            ),
            items: [
              ..._availableGroups.map(
                (group) => DropdownMenuItem(
                  value: group,
                  child: Tooltip(
                    message: group,
                    child: Text(
                      group,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              if (_allowsCustomGroup)
                DropdownMenuItem(
                  value: '__custom__',
                  child: Text(loc.customQuestionGroup),
                ),
            ],
            validator: (value) => value == null ? loc.requiredField : null,
            onChanged: (value) {
              setState(() {
                if (value == '__custom__') {
                  if (_allowsNumberedCustomGroup) {
                    final currentGroup =
                        _selectedGroup ??
                        (_availableGroups.isEmpty
                            ? ''
                            : _availableGroups.first);
                    _customGroupBase = _groupWithoutLevel(currentGroup);
                  }
                  _customGroupLevelController.clear();
                  _groupController.clear();
                  _useCustomGroup = true;
                  _selectedGroup = null;
                } else {
                  _useCustomGroup = false;
                  _selectedGroup = value;
                  if (value != null && _allowsNumberedCustomGroup) {
                    _level = _levelFromGroup(value);
                  }
                }
                _questionHint = null;
                _duplicate = false;
              });
              if (value != null && value != '__custom__') {
                _loadQuestionHint(value);
              }
            },
          ),
          if (_useCustomGroup) ...[
            Gaps.h16,
            if (_allowsNumberedCustomGroup)
              TextFormField(
                controller: _customGroupLevelController,
                onChanged: (_) => setState(() => _duplicate = false),
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                decoration: InputDecoration(
                  labelText: loc.questionGroupLevelNumber,
                  prefixText: _customGroupBase,
                  border: const OutlineInputBorder(),
                ),
              )
            else
              TextFormField(
                controller: _groupController,
                onChanged: _clearDuplicate,
                decoration: InputDecoration(
                  labelText: loc.newQuestionGroup,
                  border: const OutlineInputBorder(),
                ),
                validator: _required,
              ),
          ],
          Gaps.h16,
          if (!_allowsNumberedCustomGroup)
            DropdownButtonFormField<int>(
              initialValue: _level,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: loc.gameLevel,
                border: const OutlineInputBorder(),
              ),
              items: List.generate(
                30,
                (index) => DropdownMenuItem(
                  value: index + 1,
                  child: Text('${index + 1}'),
                ),
              ),
              onChanged: (value) {
                if (value != null) setState(() => _level = value);
              },
            ),
          if (_kind == GameQuestionKind.grammar &&
              !_usesPluralGrammarTemplate) ...[
            Gaps.h16,
            TextFormField(
              controller: _optionsController,
              minLines: 1,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: loc.answerOptions,
                helperText: loc.answerOptionsHint,
                border: const OutlineInputBorder(),
              ),
              validator: _validateOptions,
            ),
          ],

          const SizedBox(height: 12),
          ListenableBuilder(
            listenable: Listenable.merge([
              _questionController,
              _answerController,
              _optionsController,
            ]),
            builder: (_, _) =>
                GameQuestionDraftPreview(preview: _draft.preview),
          ),
          ExpansionTile(
            leading: const Icon(Icons.lightbulb_outline),
            title: Text(loc.questionEditorExamples),
            maintainState: false,
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              Text(_creationHelp(loc)),
              if (_isLoadingHint && widget.existingQuestion == null)
                const LinearProgressIndicator(),
              if (_showQuestionHint) ...[
                Gaps.h8,
                Text(loc.questionExample),
                Text(_displayHintQuestion),
                Gaps.h8,
                Text(loc.answerExample),
                Text(_questionHint!.answer),
              ],
            ],
          ),
          if (widget.existingQuestion == null)
            WidgetsGameQuestionUsage(service: _service),
        ],
      ),
    );
  }
}
