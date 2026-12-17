import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class EventEditorPopGuard extends StatefulWidget {
  const EventEditorPopGuard({
    super.key,
    required this.hasChanges,
    required this.allowExit,
    required this.saving,
    required this.child,
  });
  final bool hasChanges, allowExit, saving;
  final Widget child;

  @override
  State<EventEditorPopGuard> createState() => _EventEditorPopGuardState();
}

class _EventEditorPopGuardState extends State<EventEditorPopGuard> {
  bool _confirming = false;
  bool _discarded = false;

  Future<void> _confirmDiscard() async {
    if (_confirming || widget.saving || !widget.hasChanges) return;
    _confirming = true;
    final loc = AppLocalizations.of(context)!;
    final scope = WidgetsRouteScope.maybeOf(context);
    try {
      final discard = await showConfirmationDialog(
        context: context,
        content: loc.unsavedChangesPrompt,
        confirmText: loc.discardChanges,
        cancelText: loc.cancel,
      );
      if (!discard ||
          !mounted ||
          widget.saving ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      setState(() => _discarded = true);
      await Future<void>.delayed(Duration.zero);
      if (mounted &&
          scope?.isCurrent() != false &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:
        widget.allowExit ||
        _discarded ||
        (!widget.hasChanges && !widget.saving),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _confirmDiscard();
    },
    child: widget.child,
  );
}
