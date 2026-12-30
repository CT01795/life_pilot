import 'package:flutter/material.dart';
import 'package:life_pilot/game/model_game_question_draft.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_notebook_action_bar.dart';

/// Forms are deliberately bounded and not lazy: validate the offscreen
/// required fields too, then reveal the first field that needs attention.
bool validateQuestionEditor(GlobalKey<FormState> form) {
  final errors = form.currentState!.validateGranularly();
  if (errors.isEmpty) return true;
  revealQuestionEditorField(errors.first.context);
  return false;
}

void revealQuestionEditorField(BuildContext field) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (field.mounted) {
      Scrollable.ensureVisible(
        field,
        alignment: .15,
        duration: const Duration(milliseconds: 180),
      );
    }
  });
}

class GameQuestionEditor extends StatelessWidget {
  const GameQuestionEditor({
    super.key,
    required this.title,
    required this.gameName,
    required this.levelLabel,
    required this.adminBank,
    required this.formKey,
    required this.saving,
    required this.onSave,
    required this.fields,
    this.bankGameName,
  });

  final String title, gameName, levelLabel;
  final String? bankGameName;
  final bool adminBank, saving;
  final GlobalKey<FormState> formKey;
  final VoidCallback onSave;
  final List<Widget> fields;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        bottom: false,
        child: IgnorePointer(
          ignoring: saving,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GameNotebookCard(
                        icon: Icons.edit_note_rounded,
                        title: gameName,
                        tone: DashboardNotebookTone.honey,
                        children: [
                          Text(
                            [
                              adminBank
                                  ? loc.adminQuestionBank
                                  : loc.myQuestionBank,
                              if (bankGameName != null &&
                                  bankGameName != gameName)
                                bankGameName!,
                            ].join(' · '),
                          ),
                          Text(levelLabel, style: theme.textTheme.labelLarge),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...fields,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: NotebookActionBar(
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saving ? null : onSave,
                    style: FilledButton.styleFrom(
                      backgroundColor: DashboardNotebookTone.sage.accent(
                        context,
                      ),
                      foregroundColor: NotebookChrome.of(context).surface,
                    ),
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(loc.save),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GameQuestionDraftPreview extends StatelessWidget {
  const GameQuestionDraftPreview({super.key, required this.preview});
  final GameQuestionPreview preview;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final (:prompt, :answer, :choices) = preview;
    return GameNotebookCard(
      icon: Icons.visibility_outlined,
      title: loc.questionDraftPreview,
      children: [
        if (prompt.trim().isEmpty && answer.trim().isEmpty && choices.isEmpty)
          Text(loc.questionDraftPreviewEmpty)
        else ...[
          if (prompt.trim().isNotEmpty) Text(prompt),
          if (choices.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(loc.answerOptions),
            for (final (index, choice) in choices.indexed)
              Text('${index + 1}. $choice'),
          ],
          if (answer.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${loc.correctAnswer}: $answer'),
          ],
        ],
      ],
    );
  }
}
