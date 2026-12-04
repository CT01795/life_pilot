import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';

class WidgetsOfflineModeBadge extends StatelessWidget {
  const WidgetsOfflineModeBadge({super.key, required this.account});

  final String account;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.offlineModeLabel;
    return Tooltip(
      message: '$label · $account',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: MediaQuery.sizeOf(context).width < 440
              ? const Icon(Icons.cloud_off_outlined, size: 18)
              : Text(label),
        ),
      ),
    );
  }
}
