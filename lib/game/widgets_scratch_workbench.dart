import 'package:flutter/material.dart';
import 'package:life_pilot/game/controller_scratch_workbench.dart';
import 'package:life_pilot/game/widgets_scratch_workspace.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class ScratchWorkbench<T> extends StatelessWidget {
  const ScratchWorkbench({
    super.key,
    required this.controller,
    required this.editor,
    required this.board,
  });

  final ControllerScratchWorkbench<T> controller;
  final Widget editor, board;

  Future<void> _confirmClear(BuildContext context) async {
    if (!controller.canClear || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final source =
        WidgetsRouteScope.maybeOf(context) ??
        (changes: const AlwaysStoppedAnimation(false), isCurrent: () => true);
    await runWithSourceRouteScope(context, source, (scope) async {
      final clear = await showProtectedDialog<bool>(
        context: context,
        scope: scope,
        builder: (dialog) => AlertDialog(
          backgroundColor: notebookPaper(dialog),
          title: Text(loc.scratchClearDraft),
          content: Text(loc.scratchClearConfirmation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.clear),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
          ],
        ),
      );
      if (clear == true) controller.clearDraft(isCurrent: scope.isCurrent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scope = WidgetsRouteScope.maybeOf(context);
    final route = ModalRoute.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final visible = controller.editorVisible;
        final status = switch (controller.status) {
          ScratchRunStatus.idle => null,
          ScratchRunStatus.preparing => loc.scratchPreparing,
          ScratchRunStatus.running => loc.scratchRunning,
          ScratchRunStatus.failed => loc.scratchRunFailed,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: notebookPaper(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                child: Wrap(
                  spacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (visible)
                      FilledButton.icon(
                        onPressed: controller.busy
                            ? null
                            : () => controller.tryRun(
                                isCurrent: () =>
                                    context.mounted &&
                                    (route?.isActive ?? true) &&
                                    scope?.isCurrent() != false,
                              ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(loc.scratchTryRun),
                      ),
                    if (visible)
                      IconButton(
                        tooltip: loc.scratchClearDraft,
                        onPressed: controller.canClear
                            ? () => _confirmClear(context)
                            : null,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    TextButton.icon(
                      onPressed: controller.toggleEditor,
                      icon: Icon(visible ? Icons.grid_on : Icons.edit_note),
                      label: Text(
                        visible ? loc.scratchBackToBoard : loc.blocklyEditor,
                      ),
                    ),
                    if (status != null)
                      Semantics(liveRegion: true, child: Text(status)),
                  ],
                ),
              ),
            ),
            if (controller.busy) const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: ScratchWorkspace(
                showEditor: visible,
                editor: Column(
                  children: [
                    Row(
                      textDirection: TextDirection.ltr,
                      children: [
                        _WorkbenchLabel(
                          text: loc.scratchToolbox,
                          tone: DashboardNotebookTone.lilac,
                        ),
                        _WorkbenchLabel(
                          text: loc.scratchDraft,
                          tone: DashboardNotebookTone.honey,
                        ),
                      ],
                    ),
                    Expanded(child: editor),
                  ],
                ),
                board: board,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WorkbenchLabel extends StatelessWidget {
  const _WorkbenchLabel({required this.text, required this.tone});
  final String text;
  final DashboardNotebookTone tone;

  @override
  Widget build(BuildContext context) {
    final ink = tone.accent(context);
    return Expanded(
      child: ColoredBox(
        color: Color.alphaBlend(
          ink.withValues(alpha: .16),
          notebookPaper(context),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: ink),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
