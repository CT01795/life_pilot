import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_account_footer.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_page_footer.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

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
    this.searching = false,
    this.hasOwnAccounts,
  });

  final Widget search;
  final bool loading, failed;
  final VoidCallback onRetry;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final LedgerAccountFooter footer;
  final VoidCallback? onLoadMore;
  final Key? viewportKey;
  final bool searching;
  final bool? hasOwnAccounts;

  @override
  Widget build(BuildContext context) {
    // Cloud overviews may still have a shared-account section even when
    // the selected category has no owned accounts.
    final showEmptyAfterRows =
        itemCount > 0 && hasOwnAccounts == false && !loading && !failed;
    final empty = _LedgerAccountEmpty(searching: searching);
    return Column(
      children: [
        search,
        if (failed) WidgetsLoadError(onRetry: onRetry),
        if (loading && itemCount > 0) const LinearProgressIndicator(),
        Expanded(
          child: itemCount > 0
              ? WidgetsLedgerListViewport.rows(
                  key: viewportKey,
                  itemCount:
                      itemCount +
                      (showEmptyAfterRows ? 1 : 0) +
                      (footer == LedgerAccountFooter.hidden ? 0 : 1),
                  itemBuilder: (context, index) {
                    if (index < itemCount) return itemBuilder(context, index);
                    if (showEmptyAfterRows && index == itemCount) return empty;
                    return WidgetsLedgerPageFooter(
                      state: footer,
                      onLoadMore: onLoadMore,
                    );
                  },
                  bottomPadding: 88,
                )
              : loading
              ? const Center(child: CircularProgressIndicator())
              : failed
              ? const SizedBox.shrink()
              : Center(child: SingleChildScrollView(child: empty)),
        ),
      ],
    );
  }
}

class _LedgerAccountEmpty extends StatelessWidget {
  const _LedgerAccountEmpty({required this.searching});
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ink = DashboardNotebookTone.honey.accent(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Card(
        color: notebookPaper(context),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: ink.withValues(alpha: .22)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(
                  searching
                      ? Icons.search_off
                      : Icons.account_balance_wallet_outlined,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                searching
                    ? loc.ledgerAccountSearchEmpty
                    : loc.ledgerAccountOverviewEmpty,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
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
