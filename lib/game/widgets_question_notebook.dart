import 'package:flutter/material.dart';
import 'package:life_pilot/game/model_question_bank.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';

class GameQuestionNotebook extends StatelessWidget {
  const GameQuestionNotebook({
    super.key,
    required this.gameName,
    required this.initialLevel,
    required this.adminBank,
    required this.search,
    required this.groups,
    required this.group,
    required this.status,
    required this.filtered,
    required this.loading,
    required this.loaded,
    required this.failed,
    required this.refreshFailed,
    required this.paging,
    required this.count,
    required this.itemBuilder,
    required this.onSearch,
    required this.onGroup,
    required this.onStatus,
    required this.onAdd,
    required this.onRefresh,
    required this.onRetry,
    required this.onNextPage,
    required this.usage,
    this.bankGameName,
  });

  final String gameName;
  final String? bankGameName;
  final int initialLevel, count;
  final bool adminBank, filtered, loading, loaded, failed, refreshFailed;
  final TextEditingController search;
  final List<String> groups;
  final String? group;
  final QuestionStatusFilter status;
  final QuestionPageFooter paging;
  final IndexedWidgetBuilder itemBuilder;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onGroup;
  final ValueChanged<QuestionStatusFilter> onStatus;
  final VoidCallback onAdd, onRetry, onNextPage;
  final Future<void> Function() onRefresh;
  final Widget usage;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    void submit(String text) {
      if (loading) return;
      FocusScope.of(context).unfocus();
      onSearch(text);
    }

    final options = [
      ...groups,
      if (group != null && !groups.contains(group)) group!,
    ];
    final showFooter =
        paging.hasMore || paging.loading || paging.failed || count > 0;
    return Scaffold(
      appBar: AppBar(title: Text(loc.myQuestions)),
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          itemCount: count + 2,
          itemBuilder: (context, index) {
            if (index > 0 && index <= count) {
              return itemBuilder(context, index - 1);
            }
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GameNotebookCard(
                    icon: Icons.auto_stories_outlined,
                    title: gameName,
                    tone: DashboardNotebookTone.honey,
                    children: [
                      Text(
                        [
                          adminBank
                              ? loc.adminQuestionBank
                              : loc.myQuestionBank,
                          if (bankGameName != null && bankGameName != gameName)
                            bankGameName!,
                        ].join(' · '),
                      ),
                      Text(loc.questionNotebookLevel(initialLevel)),
                      if (loaded) usage,
                      const SizedBox(height: 12),
                      TextField(
                        controller: search,
                        textInputAction: TextInputAction.search,
                        onSubmitted: submit,
                        decoration: InputDecoration(
                          labelText: loc.search,
                          helperText: loc.questionSearchGuidance,
                          helperMaxLines: 3,
                          border: const OutlineInputBorder(),
                          suffixIcon: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: search,
                            builder: (_, value, _) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (value.text.isNotEmpty)
                                  IconButton(
                                    tooltip: loc.clear,
                                    onPressed: loading
                                        ? null
                                        : () {
                                            search.clear();
                                            submit('');
                                          },
                                    icon: const Icon(Icons.clear),
                                  ),
                                IconButton(
                                  tooltip: loc.search,
                                  onPressed: loading
                                      ? null
                                      : () => submit(search.text),
                                  icon: const Icon(Icons.search),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: ValueKey(group),
                        initialValue: group ?? '',
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: loc.questionGroup,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: '',
                            child: Text(loc.questionNotebookAllGroups),
                          ),
                          for (final option in options)
                            DropdownMenuItem(
                              value: option,
                              child: Text(
                                option,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: loading
                            ? null
                            : (value) => onGroup(value == '' ? null : value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<QuestionStatusFilter>(
                        initialValue: status,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: loc.questionStatus,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem(
                            value: QuestionStatusFilter.all,
                            child: Text(loc.allQuestionStatuses),
                          ),
                          DropdownMenuItem(
                            value: QuestionStatusFilter.active,
                            child: Text(loc.activeQuestion),
                          ),
                          DropdownMenuItem(
                            value: QuestionStatusFilter.inactive,
                            child: Text(loc.inactiveQuestion),
                          ),
                        ],
                        onChanged: loading
                            ? null
                            : (value) {
                                if (value != null) onStatus(value);
                              },
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: loading ? null : onAdd,
                          icon: const Icon(Icons.add),
                          label: Text(loc.addQuestion),
                        ),
                      ),
                    ],
                  ),
                  if (loading) const LinearProgressIndicator(),
                  if (failed || refreshFailed)
                    WidgetsLoadError(onRetry: onRetry),
                  if (!loading &&
                      !failed &&
                      !refreshFailed &&
                      loaded &&
                      count == 0 &&
                      !paging.hasMore)
                    GameNotebookCard(
                      icon: filtered
                          ? Icons.search_off_outlined
                          : Icons.note_add_outlined,
                      title: filtered
                          ? loc.questionNotebookNoMatches
                          : loc.noMyQuestions,
                      children: const [],
                    ),
                ],
              );
            }
            if (!showFooter || loading || failed || refreshFailed) {
              return const SizedBox.shrink();
            }
            return Center(
              child: Column(
                children: [
                  Text(paging.failed ? loc.questionNotebookAppendFailed : ''),
                  if (paging.loading)
                    const SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (paging.hasMore || paging.failed)
                    TextButton(
                      onPressed: onNextPage,
                      child: Text(
                        paging.failed ? loc.retry : loc.clickHereToSeeMore,
                      ),
                    )
                  else
                    Text(loc.noMoreData),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
