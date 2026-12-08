import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';

class WidgetsLedgerPageFooter extends StatelessWidget {
  const WidgetsLedgerPageFooter({
    super.key,
    required this.state,
    required this.onLoadMore,
  });

  final LedgerAccountFooter state;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    if (state == LedgerAccountFooter.hidden) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Center(
        child: switch (state) {
          LedgerAccountFooter.hidden => const SizedBox.shrink(),
          LedgerAccountFooter.loading => const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          LedgerAccountFooter.exhausted => Text(
            loc.noMoreData,
            textAlign: TextAlign.center,
          ),
          LedgerAccountFooter.more || LedgerAccountFooter.retry => TextButton(
            onPressed: onLoadMore,
            child: Text(
              state == LedgerAccountFooter.retry
                  ? loc.retry
                  : loc.clickHereToSeeMore,
            ),
          ),
        },
      ),
    );
  }
}
