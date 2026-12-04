import 'package:flutter/material.dart';
import 'package:life_pilot/auth/widgets_offline_mode_badge.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class WidgetsLedgerDetailAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const WidgetsLedgerDetailAppBar({
    super.key,
    required this.accountName,
    required this.onBack,
    this.offlineAccount,
  });
  final String accountName;
  final VoidCallback onBack;
  final String? offlineAccount;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AppBar(
      leading: IconButton(
        tooltip: loc.back,
        icon: const Icon(Icons.arrow_back),
        onPressed: onBack,
      ),
      title: Text(accountName, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        if (offlineAccount case final String account)
          WidgetsOfflineModeBadge(account: account),
      ],
    );
  }
}
