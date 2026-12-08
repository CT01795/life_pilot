import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';

class WidgetsLedgerAccountOverview extends StatelessWidget {
  const WidgetsLedgerAccountOverview({
    super.key,
    required this.search,
    required this.loading,
    required this.failed,
    required this.onRetry,
    required this.itemCount,
    required this.itemBuilder,
    this.footer = LedgerAccountFooter.hidden,
    this.onLoadMore,
    this.viewportKey,
  });

  final Widget search;
  final bool loading, failed;
  final VoidCallback onRetry;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final LedgerAccountFooter footer;
  final VoidCallback? onLoadMore;
  final Key? viewportKey;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      search,
      if (failed) WidgetsLoadError(onRetry: onRetry),
      if (loading && itemCount > 0) const LinearProgressIndicator(),
      Expanded(
        child: itemCount > 0
            ? WidgetsLedgerListViewport.rows(
                key: viewportKey,
                itemCount:
                    itemCount + (footer == LedgerAccountFooter.hidden ? 0 : 1),
                itemBuilder: (context, index) => index == itemCount
                    ? WidgetsLedgerPageFooter(
                        state: footer,
                        onLoadMore: onLoadMore,
                      )
                    : itemBuilder(context, index),
                bottomPadding: 88,
              )
            : loading
            ? const Center(child: CircularProgressIndicator())
            : failed
            ? const SizedBox.shrink()
            : Center(
                child: Text(AppLocalizations.of(context)!.accountListEmpty),
              ),
      ),
    ],
  );
}

class LedgerAccountAddButton extends StatelessWidget {
  const LedgerAccountAddButton({
    super.key,
    required this.points,
    required this.onPressed,
  });

  final bool points;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return FloatingActionButton(
      heroTag: null,
      tooltip: points ? loc.createPointsAccount : loc.createAccountingAccount,
      onPressed: onPressed,
      child: const Icon(Icons.add, size: 50),
    );
  }
}
