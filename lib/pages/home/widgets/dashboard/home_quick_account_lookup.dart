import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Keep the chosen account across retries; never reopen the account picker.
Future<T?> resolveHomeQuickAccount<T>(
  BuildContext context, {
  required RouteViewScope scope,
  required Future<T?> Function() read,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  while (current()) {
    final result = await ControllerHomeQuickEntry.readAccount(
      isCurrent: current,
      read: read,
    );
    if (!current()) return null;
    final loc = AppLocalizations.of(context)!;
    switch (result.status) {
      case HomeQuickAccountStatus.found:
        return result.account;
      case HomeQuickAccountStatus.obsolete:
        return null;
      case HomeQuickAccountStatus.missing:
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(loc.ledgerQuickAccountMissing)));
        return null;
      case HomeQuickAccountStatus.unavailable:
        final retry = await showProtectedDialog<bool>(
          context: context,
          scope: scope,
          builder: (dialog) => AlertDialog(
            content: Text(loc.accountListLoadFailed),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(loc.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(loc.retry),
              ),
            ],
          ),
        );
        if (retry != true) return null;
    }
  }
  return null;
}
