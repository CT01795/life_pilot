import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/logger.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';

/// Shared confirmation and feedback. The supplied controller owns the write.
Future<bool> runEventDeletion(
  BuildContext context, {
  required String name,
  required Future<void> Function() remove,
  AppLocalizations? strings,
  bool Function()? isCurrent,
  String? Function(Object)? explainError,
}) async {
  final loc = strings ?? AppLocalizations.of(context)!;
  final confirmed = await showConfirmationDialog(
    content: '${loc.eventDelete}「$name」？',
    confirmText: loc.delete,
    cancelText: loc.cancel,
  );
  bool canShow() => context.mounted && isCurrent?.call() != false;
  if (!confirmed || !canShow()) return false;

  void notify(String message, {bool failed = false}) {
    if (!canShow()) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failed ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  try {
    await remove();
  } catch (error, stackTrace) {
    logger.e('Delete event failed', error: error, stackTrace: stackTrace);
    notify(explainError?.call(error) ?? loc.deleteError, failed: true);
    return false;
  }
  notify(loc.deleteOk);
  return true;
}
