import 'package:flutter/material.dart';

/// Opens a linked ledger above its source route. The picker and the detail can
/// be dismissed independently, without rebuilding the source calendar or memory.
Future<T?> openLinkedLedgerDetail<T extends Object>({
  required BuildContext context,
  required bool Function() isCurrent,
  required Future<T?> Function() findAccount,
  required Future<T?> Function() pickAccount,
  required Widget Function(BuildContext, T, VoidCallback) buildDetail,
  Future<void> Function()? confirmAccess,
}) async {
  bool current() => context.mounted && isCurrent();
  if (!current()) return null;
  final linked = await findAccount();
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
