import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_protected_read_retry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Keep the chosen account across retries; never reopen the account picker.
Future<T?> resolveHomeQuickAccount<T>(
  BuildContext context, {
  required RouteViewScope scope,
  required Future<T?> Function() read,
}) async {
  final result = await readWithProtectedRetry<({T? account})>(
    context,
    scope: scope,
    read: () async => (account: await read()),
    errorMessage: (loc) => loc.accountListLoadFailed,
  );
  if (result == null || !context.mounted || !scope.isCurrent()) return null;
  if (result.account == null) {
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(loc.ledgerQuickAccountMissing)));
  }
  return result.account;
}
