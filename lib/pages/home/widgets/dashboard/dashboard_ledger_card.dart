import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/dashboard/model_dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_card_header.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_header_summary.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_notebook_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_section_loading.dart';
import 'package:life_pilot/utils/const.dart';

/// Shared layout. Data access, account selection and navigation are inputs.
class DashboardLedgerCard extends StatelessWidget {
  const DashboardLedgerCard({
    super.key,
    required this.points,
    required this.state,
    required this.isExpanded,
    required this.onExpansionChanged,
    required this.selector,
    required this.onQuickAdd,
    required this.onOpen,
    required this.onRetrySummary,
    required this.onRetryPreview,
    this.totals,
    this.sharedPreview,
  });

  final bool points, isExpanded;
  final DashboardLedgerCardState state;
  final ValueChanged<bool> onExpansionChanged;
  final Widget selector;
  final VoidCallback? onQuickAdd, onOpen;
  final Future<void> Function() onRetrySummary, onRetryPreview;
  final Widget? totals, sharedPreview;
  static final _formatters = <(String, bool), NumberFormat>{};

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final title = points ? loc.pointsRecord : loc.accountRecords;
    final todayLabel = points ? loc.todayPoints : loc.todayIncomeExpense;
    final today = state.today;
    final showActions =
        state.accountId != null || today != null || sharedPreview != null;
    final showHeaderActions = isExpanded && showActions;
    final formatter = _formatters.putIfAbsent((
      loc.localeName,
      points,
    ), () => NumberFormat(points ? '#,###' : '#,##0.##', loc.localeName));
    String amount(num value) => [
      formatter.format(value),
      if (!points && state.currency.isNotEmpty) state.currency,
    ].join(' ');

    final tone = points
        ? DashboardNotebookTone.honey
        : DashboardNotebookTone.clay;
    return DashboardNotebookCard(
      tone: tone,
      child: Padding(
        padding: Insets.all12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardCardHeader(
              icon: points
                  ? Icons.stars_outlined
                  : Icons.account_balance_wallet_outlined,
              accent: tone.accent(context),
              title: title,
              trailingWidth: showHeaderActions ? 284 : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showHeaderActions) ...[
                    IconButton(
                      tooltip: points
                          ? loc.addPointDetail
                          : loc.addAccountingDetail,
                      onPressed: onQuickAdd,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Gaps.w8,
                    Expanded(child: selector),
                  ] else if (sharedPreview != null)
                    Text(loc.ledgerSharedAccount)
                  else if (today != null || state.summary.loading)
                    DashboardHeaderSummary(
                      value: today == null ? '' : amount(today),
                      tooltip: todayLabel,
                      isLoading: state.summary.loading,
                    ),
                  IconButton(
                    tooltip: isExpanded
                        ? loc.collapseSection
                        : loc.expandSection,
                    onPressed: () => onExpansionChanged(!isExpanded),
                    icon: AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      child: const Icon(Icons.keyboard_arrow_down),
                    ),
                  ),
                ],
              ),
            ),
            if (sharedPreview == null && state.summary.failed)
              DashboardLoadFailure(
                sectionLabel: todayLabel,
                onRetry: onRetrySummary,
              ),
            if (isExpanded) ...[
              if (sharedPreview case final shared?)
                shared
              else if (today == null) ...[
                if (state.summary.loading) const DashboardSectionLoading(),
              ] else if (state.accountId == null) ...[
                if (state.summary.loading)
                  const DashboardSectionLoading()
                else if (!state.summary.failed)
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(loc.selectAccount),
                  ),
              ] else ...[
                Gaps.h16,
                ?totals,
                const Divider(),
                if (!state.preview.failed)
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: loc.refreshList,
                      onPressed: state.preview.loading ? null : onRetryPreview,
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                if (state.preview.loading && state.rows.isNotEmpty)
                  const LinearProgressIndicator(),
                if (state.preview.failed)
                  DashboardLoadFailure(onRetry: onRetryPreview),
                if (state.preview.loading && state.rows.isEmpty)
                  const DashboardSectionLoading()
                else if (!state.preview.failed &&
                    !state.summary.failed &&
                    state.rows.isEmpty)
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(loc.noInfoAvailable),
                  ),
                for (final row in state.rows.take(5))
                  ListTile(
                    dense: true,
                    title: Text(
                      row.description,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      row.group ?? '',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    trailing: Text(
                      amount(row.value),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: row.value < 0 ? colors.error : colors.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
              if (showActions)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: onOpen,
                    child: Text(loc.clickHereToSeeMore),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
