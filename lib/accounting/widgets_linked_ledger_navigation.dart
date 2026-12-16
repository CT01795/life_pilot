import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Opens a linked ledger above its source route. The picker and the detail can
/// be dismissed independently, without rebuilding the source calendar or memory.
Future<T?> openLinkedLedgerDetail<T extends Object>({
  required BuildContext context,
  required bool Function() isCurrent,
  required Future<T?> Function() findAccount,
  required Future<T?> Function() pickAccount,
  required Widget Function(BuildContext, T, VoidCallback) buildDetail,
  Future<void> Function()? confirmAccess,
  Listenable? scopeChanges,
}) async {
  bool current() => context.mounted && isCurrent();
  if (!current()) return null;
  T? linked;
  while (true) {
    try {
      linked = await findAccount();
      break;
    } catch (_) {
      if (!current()) return null;
      final loc = AppLocalizations.of(context)!;
      final retry = await showProtectedDialog<bool>(
        context: context,
        scope: scopeChanges == null
            ? null
            : (changes: scopeChanges, isCurrent: current),
        builder: (dialog) => AlertDialog(
          content: Text(loc.accountListLoadFailed),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(loc.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(loc.retry),
            ),
          ],
        ),
      );
      if (retry != true || !current()) return null;
    }
  }
  if (!current()) return null;
  final account = linked ?? await pickAccount();
  if (account == null || !current()) return null;
  if (confirmAccess != null) await confirmAccess();
  if (!current()) return null;
  var changed = false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (detail) => buildDetail(detail, account, () => changed = true),
    ),
  );
  return current() && changed ? account : null;
}
