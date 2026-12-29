import 'package:flutter/material.dart';
import 'package:life_pilot/game/game_public_labels.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/game/model_game_level_picker.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<int?> showGameLevelPicker(
  BuildContext context, {
  required GameLevelPickerData data,
  required RouteViewScope scope,
}) async {
  if (!context.mounted || !scope.isCurrent()) return null;
  final route = ModalRoute.of(context);
  int? selected;
  await runWithSourceRouteScope(context, scope, (scope) async {
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: notebookPaper(context),
      builder: (_) => WidgetsRouteScope(
        changes: scope.changes,
        isCurrent: scope.isCurrent,
        child: _GameLevelPicker(data: data, isCurrent: scope.isCurrent),
      ),
    );
    if (scope.isCurrent() && route?.isCurrent != false) selected = result;
  });
  return selected;
}

class _GameLevelPicker extends StatefulWidget {
  const _GameLevelPicker({required this.data, required this.isCurrent});

  final GameLevelPickerData data;
  final bool Function() isCurrent;

  @override
  State<_GameLevelPicker> createState() => _GameLevelPickerState();
}

class _GameLevelPickerState extends State<_GameLevelPicker> {
  late GameLevelOption? _draft = widget.data.levels
      .where(
        (option) => option.unlocked && option.level == widget.data.selected,
      )
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final style = Theme.of(context).textTheme;
    final data = widget.data;
    final number = NumberFormat.decimalPattern(loc.localeName);
    String levelLabel(int? level) =>
        level == null ? '—' : '${loc.gameLevel} ${number.format(level)}';
    String bankLabel(GameLevelBank bank) => switch (bank) {
      GameLevelBank.builtIn => loc.gameLevelBuiltIn,
      GameLevelBank.device => loc.myQuestionBank,
      GameLevelBank.admin => loc.adminQuestionBank,
      GameLevelBank.personal => loc.myQuestionBank,
    };
    final last = data.lastPlayed;
    final lastLabel = last != null && last.bank != data.bank
        ? '${levelLabel(last.level)} · ${bankLabel(last.bank)}'
        : levelLabel(last?.level);
    return FractionallySizedBox(
      heightFactor: .86,
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                itemCount: data.levels.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return GameNotebookCard(
                      icon: Icons.flag_outlined,
                      title: loc.gameLevelPickerTitle,
                      tone: DashboardNotebookTone.honey,
                      children: [
                        Text(
                          publicGameLabel(loc, data.gameName),
                          style: style.titleMedium,
                        ),
                        Text('${loc.questionBank} · ${bankLabel(data.bank)}'),
                        if (data.bank == GameLevelBank.device)
                          Text(loc.dataStorageLocal, style: style.bodySmall),
                        const SizedBox(height: 8),
                        Text(
                          '${loc.gameLevelCurrent} · ${levelLabel(data.selected)}',
                        ),
                        Text('${loc.gameLevelLastPlayed} · $lastLabel'),
                        if (data.progressLoading) Text(loc.loading),
                      ],
                    );
                  }
                  final item = data.levels[index - 1];
                  final (status, icon, tone) = switch ((
                    item.unlocked,
                    item.passed,
                    item.bankState,
                  )) {
                    (false, _, _) => (
                      loc.gameLevelLocked,
                      Icons.lock_outline,
                      DashboardNotebookTone.lilac,
                    ),
                    (_, _, GameLevelBankState.missing) => (
                      loc.gameBankNotDownloaded,
                      Icons.download_outlined,
                      DashboardNotebookTone.clay,
                    ),
                    (_, _, GameLevelBankState.empty) => (
                      data.bank == GameLevelBank.device
                          ? loc.gameBankNoPlayable
                          : loc.questionBankInsufficient,
                      Icons.quiz_outlined,
                      DashboardNotebookTone.clay,
                    ),
                    (_, _, GameLevelBankState.tooFew) => (
                      loc.threeQuestionsRequired,
                      Icons.quiz_outlined,
                      DashboardNotebookTone.clay,
                    ),
                    (_, _, GameLevelBankState.failed) => (
                      loc.gameBankReadFailed,
                      Icons.error_outline,
                      DashboardNotebookTone.clay,
                    ),
                    (_, true, _) => (
                      loc.gameLevelPassed,
                      Icons.emoji_events_outlined,
                      DashboardNotebookTone.honey,
                    ),
                    (_, _, GameLevelBankState.unchecked) => (
                      loc.gameLevelCheckOnStart,
                      Icons.fact_check_outlined,
                      DashboardNotebookTone.sage,
                    ),
                    _ => (
                      loc.gameLevelPlayable,
                      Icons.play_circle_outline,
                      DashboardNotebookTone.sage,
                    ),
                  };
                  final ink = tone.accent(context);
                  return ListTile(
                    key: ValueKey(('level-choice', item.id)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    enabled: item.unlocked,
                    selected: item == _draft,
                    selectedColor: ink,
                    selectedTileColor: ink.withValues(alpha: .11),
                    leading: Icon(icon, color: ink),
                    title: Text(levelLabel(item.level)),
                    subtitle: Text(
                      [
                        status,
                        if (item.passed && status != loc.gameLevelPassed)
                          loc.gameLevelPassed,
                        if (item.level == data.selected) loc.gameLevelCurrent,
                        if (last?.bank == data.bank &&
                            last?.level == item.level)
                          loc.gameLevelLastPlayed,
                      ].join(' · '),
                    ),
                    trailing: item == _draft
                        ? const Icon(Icons.check_circle_outline)
                        : null,
                    onTap: !item.unlocked
                        ? null
                        : () {
                            if (widget.isCurrent()) {
                              setState(() => _draft = item);
                            }
                          },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(loc.cancel),
                  ),
                  FilledButton(
                    onPressed: _draft == null
                        ? null
                        : () {
                            if (widget.isCurrent()) {
                              Navigator.pop(context, _draft!.level);
                            }
                          },
                    child: Text(loc.confirm),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
