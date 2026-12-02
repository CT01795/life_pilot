import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class WidgetsLedgerDetailAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const WidgetsLedgerDetailAppBar({
    super.key,
    required this.accountName,
    required this.onBack,
    this.onAdd,
  });
  final String accountName;
  final VoidCallback onBack;
  final VoidCallback? onAdd;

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
        if (onAdd != null)
          IconButton(
            tooltip: loc.add,
            icon: const Icon(Icons.add),
            onPressed: onAdd,
          ),
      ],
    );
  }
}
