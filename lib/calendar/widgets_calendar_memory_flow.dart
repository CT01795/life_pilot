import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';

Future<bool> runCalendarMemorySave(
  BuildContext context, {
  required String eventName,
  required AppLocalizations loc,
  required bool Function() isCurrent,
  required Future<bool> Function() readExisting,
  required Future<bool> Function(bool replaceExisting) save,
}) async {
  bool active() => context.mounted && isCurrent();
  void show(String message) {
    if (active()) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  if (!active()) return false;
  try {
    final exists = await readExisting();
    if (!active()) return false;
    final confirmed = await confirmCalendarMemorySave(
      eventName: eventName,
      loc: loc,
      isAlreadyAdded: exists,
    );
    if (!active()) return false;
    if (!confirmed) return exists;
    final saved = await save(exists);
    if (!active()) return false;
    show(saved ? loc.memoryAddOk : loc.eventSaveFailed);
    return saved || exists;
  } catch (_) {
    show(loc.eventSaveFailed);
    return false;
  }
}
