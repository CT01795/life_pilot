import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class EventEditorPopGuard extends StatefulWidget {
  const EventEditorPopGuard({
    super.key,
    required this.hasChanges,
    required this.allowExit,
    required this.saving,
    required this.child,
    this.notebook = false,
    this.captureScope,
  });
  final bool hasChanges, allowExit, saving;
  final bool notebook;
  final RouteViewScope Function()? captureScope;
  final Widget child;

  @override
  State<EventEditorPopGuard> createState() => _EventEditorPopGuardState();
}

class _EventEditorPopGuardState extends State<EventEditorPopGuard> {
  bool _confirming = false;

  Future<void> _confirmDiscard() async {
    if (_confirming ||
        widget.saving ||
        widget.allowExit ||
        !widget.hasChanges) {
      return;
    }
    final source = ModalRoute.of(context);
    if (source?.isCurrent != true) return;
    final loc = AppLocalizations.of(context)!;
    final scopes = [
      ?WidgetsRouteScope.maybeOf(context),
      ?widget.captureScope?.call(),
    ];
    final scope = (
      changes: Listenable.merge(scopes.map((scope) => scope.changes)),
      isCurrent: () => scopes.every((scope) => scope.isCurrent()),
    );
    _confirming = true;
    try {
      await runWithSourceRouteScope(context, scope, (active) async {
        final discard = widget.notebook
            ? await showProtectedDialog<bool>(
                context: context,
                scope: active,
                builder: (_) => const _NotebookDiscardDialog(),
              )
            : await showConfirmationDialog(
                context: context,
                scope: active,
                content: loc.unsavedChangesPrompt,
                confirmText: loc.discardChanges,
                cancelText: loc.cancel,
              );
        if (discard == true &&
            mounted &&
            active.isCurrent() &&
            !widget.saving &&
            source?.isCurrent == true) {
          // This explicit pop only applies to the captured editor route.
          // No temporary canPop flag can leak into a later back action.
          source!.navigator?.pop();
        }
      });
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: widget.allowExit || (!widget.hasChanges && !widget.saving),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _confirmDiscard();
    },
    child: widget.child,
  );
}

class _NotebookDiscardDialog extends StatelessWidget {
  const _NotebookDiscardDialog();

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final sage = DashboardNotebookTone.sage.accent(context);
    final clay = DashboardNotebookTone.clay.accent(context);
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      scrollable: true,
      title: Text(loc.eventDraftLeaveTitle),
      content: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: clay.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(Icons.edit_note_outlined, color: clay),
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(loc.eventDraftLeaveHint)),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(loc.eventDraftDiscard),
        ),
        FilledButton(
          autofocus: true,
          style: FilledButton.styleFrom(
            backgroundColor: sage,
            foregroundColor: notebookPaper(context),
          ),
          onPressed: () => Navigator.pop(context, false),
          child: Text(loc.eventDraftKeepEditing),
        ),
      ],
    );
  }
}
