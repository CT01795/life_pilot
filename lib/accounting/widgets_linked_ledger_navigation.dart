import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

final _activeLinkedLedgers = Expando<bool Function()>();

/// Opens a linked ledger above its source route. The picker and the detail can
/// be dismissed independently, without rebuilding the source calendar or memory.
Future<T?> openLinkedLedgerDetail<T extends Object>({
  required BuildContext context,
  required RouteViewScope scope,
  required Future<T?> Function() findAccount,
  required Future<T?> Function() pickAccount,
  required Widget Function(BuildContext, T, VoidCallback) buildDetail,
  Future<void> Function()? confirmAccess,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  if (!current()) return null;
  final source = ModalRoute.of(context) ?? context;
  if (_activeLinkedLedgers[source]?.call() == true) return null;
  final operation = current;
  _activeLinkedLedgers[source] = operation;
  try {
    return await _openLinkedLedgerDetail(
      context: context,
      scope: (changes: scope.changes, isCurrent: current),
      findAccount: findAccount,
      pickAccount: pickAccount,
      buildDetail: buildDetail,
      confirmAccess: confirmAccess,
    );
  } finally {
    if (identical(_activeLinkedLedgers[source], operation)) {
      _activeLinkedLedgers[source] = null;
    }
  }
}

Future<T?> _openLinkedLedgerDetail<T extends Object>({
  required BuildContext context,
  required RouteViewScope scope,
  required Future<T?> Function() findAccount,
  required Future<T?> Function() pickAccount,
  required Widget Function(BuildContext, T, VoidCallback) buildDetail,
  required Future<void> Function()? confirmAccess,
}) async {
  final current = scope.isCurrent;
  // A successful lookup can find no link; only then should we open the picker.
  final lookup = await readWithProtectedRetry<({T? account})>(
    context,
    scope: scope,
    read: () async => (account: await findAccount()),
    errorMessage: (loc) => loc.accountListLoadFailed,
  );
  if (lookup == null || !current()) return null;
  final account = lookup.account ?? await pickAccount();
  if (account == null || !current()) return null;
  if (confirmAccess != null) await confirmAccess();
  if (!current()) return null;
  var changed = false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (detail) => WidgetsRouteScope(
        changes: scope.changes,
        isCurrent: current,
        child: buildDetail(detail, account, () => changed = true),
      ),
    ),
  );
  return current() && changed ? account : null;
}
