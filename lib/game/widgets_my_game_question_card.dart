import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

enum _QuestionAction { edit, toggle, delete }

/// Answers and options are already in the list's snapshot; expanding never reads.
class WidgetsMyGameQuestionCard extends StatelessWidget {
  const WidgetsMyGameQuestionCard({
    super.key,
    required this.id,
    required this.title,
    required this.group,
    required this.active,
    required this.details,
    required this.busy,
    required this.enabled,
    required this.edit,
    required this.toggle,
    required this.delete,
    this.level,
    this.summary,
  });

  final String id, title, group;
  final bool active, busy, enabled;
  final WidgetBuilder details;
  final VoidCallback edit, toggle, delete;
  final int? level;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final accent =
        (active ? DashboardNotebookTone.sage : DashboardNotebookTone.lilac)
            .accent(context);
    final description = summary;
    return RepaintBoundary(
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        elevation: 0,
        color: notebookPaper(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: accent.withValues(alpha: .22)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        [
                          if (group.isNotEmpty) group,
                          if (level != null) '${loc.gameLevel} $level',
                          active ? loc.activeQuestion : loc.inactiveQuestion,
                        ].join(' · '),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accent,
                        ),
                      ),
                    ),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else
                      PopupMenuButton<_QuestionAction>(
                        enabled: enabled,
                        tooltip: loc.moreActions,
                        onSelected: (action) => switch (action) {
                          _QuestionAction.edit => edit(),
                          _QuestionAction.toggle => toggle(),
                          _QuestionAction.delete => delete(),
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: _QuestionAction.edit,
                            child: Text(loc.edit),
                          ),
                          PopupMenuItem(
                            value: _QuestionAction.toggle,
                            child: Text(
                              active
                                  ? loc.deactivateQuestion
                                  : loc.reactivateQuestion,
                            ),
                          ),
                          PopupMenuItem(
                            value: _QuestionAction.delete,
                            child: Text(loc.delete),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              ExpansionTile(
                key: PageStorageKey(('question-details', id)),
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (description != null && description.isNotEmpty)
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    Text(
                      loc.questionNotebookAnswers,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [Builder(builder: details)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
