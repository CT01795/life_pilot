import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/record_statistics/service_offline_record_statistics.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/accounting/income_expense_item.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/account_selector_button.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_card_header.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_header_summary.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_section_loading.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_record_navigation.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

class IncomeExpenseSummaryCard extends StatelessWidget {
  static final Map<String, NumberFormat> _formatters = {};

  final bool isExpanded;
  final ValueChanged<bool> onExpansionChanged;
  final ServiceOfflineRecordStatistics? offline;
  final String? localAccountId;
  final List<IncomeExpenseItem> localRecords;
  final num localToday;
  final String localCurrency;
  final VoidCallback? localOpenAccount;
  final VoidCallback? localQuickAdd;
  final Widget? localSelector;
  final bool localLoading;
  final Future<void> Function()? localRetry;

  const IncomeExpenseSummaryCard({
    super.key,
    required this.isExpanded,
    required this.onExpansionChanged,
    this.offline,
    this.localAccountId,
    this.localRecords = const [],
    this.localToday = 0,
    this.localCurrency = '',
    this.localOpenAccount,
    this.localQuickAdd,
    this.localSelector,
    this.localLoading = false,
    this.localRetry,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final local = offline != null;
    final shared = local
        ? null
        : context.select(
            (ControllerDashboard c) => c.sharedLedger(points: false),
          );
    final colorScheme = Theme.of(context).colorScheme;
    final records = local
        ? localRecords
        : context.select<ControllerDashboard, List<IncomeExpenseItem>>(
            (m) => m.state.todayIncomeExpense,
          );
    final preview = local
        ? (loading: localLoading, failed: localRetry != null)
        : context.select(
            (ControllerDashboard c) => c.ledgerPreviewStatus(false),
          );
    final summary = local
        ? (loading: false, failed: false)
        : context.select(
            (ControllerDashboard c) => (
              loading: c.isLoading(DashboardSection.accounting),
              failed: c.hasFailed(DashboardSection.accounting),
            ),
          );
    final hasSelectedAccount = local
        ? localAccountId != null
        : context.select<ControllerDashboard, bool>(
            (m) => m.setting.accountingAccountId != null,
          );

    final todayTotal = local
        ? localToday
        : context.select<ControllerDashboard, num>(
            (m) => m.state.todayAccountingTotal,
          );
    final accountTotal = local
        ? null
        : context.select<ControllerDashboard, num>(
            (m) => m.state.accountingTotal,
          );
    final accountId = local
        ? localAccountId
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.accountingAccountId,
          );
    final currency = local
        ? localCurrency
        : context.select<ControllerDashboard, String>(
            (m) => m.state.accountingCurrency,
          );

    final formatter = _formatters.putIfAbsent(
      loc.localeName,
      () => NumberFormat('#,##0.##', loc.localeName),
    );

    return Card(
      color: colorScheme.brightness == Brightness.dark
          ? colorScheme.surfaceContainerHigh
          : const Color(0xFFE5DDED),
      elevation: 2,
      child: Padding(
        padding: Insets.all12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardCardHeader(
              icon: Icons.account_balance_wallet,
              title: loc.accountRecords,
              trailingWidth: isExpanded ? 284 : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isExpanded) ...[
                    IconButton(
                      tooltip: loc.addAccountingDetail,
                      onPressed: local
                          ? localQuickAdd
                          : context.select<ControllerDashboard, bool>(
                              (c) =>
                                  c.quickEntry.switchingLedger(points: false),
                            )
                          ? null
                          : () => openHomeAccountingQuickAdd(context),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Gaps.w8,
                    Expanded(
                      child: local
                          ? (localSelector ?? const SizedBox.shrink())
                          : const AccountSelectorButton(),
                    ),
                  ],
                  if (!isExpanded && shared != null)
                    Text(loc.ledgerSharedAccount),
                  if (!isExpanded && shared == null)
                    DashboardHeaderSummary(
                      value: '${formatter.format(todayTotal)} $currency',
                      tooltip: loc.todayIncomeExpense,
                      isLoading: summary.loading,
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
            if (isExpanded) ...[
              if (shared != null)
                SharedLedgerHomePreview(
                  key: ValueKey(shared.id),
                  kind: LedgerKind.accounting,
                  id: shared.id,
                  name: shared.name,
                  snapshot: context.select(
                    (ControllerDashboard c) => c.sharedSummary(points: false),
                  ),
                  onRefresh: () => context
                      .read<ControllerDashboard>()
                      .refreshSharedSummary(points: false),
                )
              else if (!hasSelectedAccount)
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(loc.selectAccount),
                )
              else ...[
                Gaps.h16,
                WidgetsRecordTotals(
                  accountId: accountId ?? '',
                  kind: RecordStatisticsKind.accounting,
                  currency: currency,
                  total: accountTotal,
                  revision: records,
                  showStatistics: false,
                  offline: offline,
                ),
                if (summary.failed)
                  TextButton.icon(
                    onPressed: () {
                      final account = context.read<ModelAuthView>().account;
                      if (account != null) {
                        context.read<ControllerDashboard>().retrySection(
                          section: DashboardSection.accounting,
                          account: account,
                        );
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text('${loc.retry} · ${loc.todayIncomeExpense}'),
                  ),
                const Divider(),
                if (preview.loading && records.isNotEmpty)
                  const LinearProgressIndicator(),
                if (preview.failed)
                  DashboardLoadFailure(
                    onRetry:
                        localRetry ??
                        () => context
                            .read<ControllerDashboard>()
                            .retryLedgerPreview(points: false),
                  ),
                if (preview.loading && records.isEmpty)
                  const DashboardSectionLoading()
                else if (!preview.failed && records.isEmpty)
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(loc.noInfoAvailable),
                  ),
                if (records.isNotEmpty)
                  ...records
                      .take(5)
                      .map(
                        (record) => ListTile(
                          dense: true,
                          title: Text(
                            record.description,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          subtitle: Text(
                            record.group == null || record.group!.isEmpty
                                ? ''
                                : record.group!,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          trailing: Text(
                            '${formatter.format(record.value)} $currency',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: record.value < 0
                                      ? colorScheme.error
                                      : colorScheme.onSurface,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    if (local) {
                      localOpenAccount?.call();
                      return;
                    }
                    if (context.read<ControllerDashboard>().sharedLedger(
                              points: false,
                            ) !=
                            null ||
                        context
                                .read<ControllerDashboard>()
                                .setting
                                .accountingAccountId !=
                            null) {
                      await openHomeAccountingDetails(context);
                    } else if (context.mounted) {
                      context.read<ControllerPageMain>().changePage(
                        PageType.accountRecords,
                      );
                    }
                  },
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
