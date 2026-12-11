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
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/model/point/point_record_item.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_card_header.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_load_failure.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_header_summary.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_section_loading.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_record_navigation.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/point_selector_button.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

class PointSummaryCard extends StatelessWidget {
  static final Map<String, NumberFormat> _formatters = {};

  final bool isExpanded;
  final ValueChanged<bool> onExpansionChanged;
  final ServiceOfflineRecordStatistics? offline;
  final String? localAccountId;
  final List<PointRecordItem> localRecords;
  final int localToday;
  final VoidCallback? localOpenAccount;
  final VoidCallback? localQuickAdd;
  final Widget? localSelector;
  final bool localLoading;
  final Future<void> Function()? localRetry;

  const PointSummaryCard({
    super.key,
    required this.isExpanded,
    required this.onExpansionChanged,
    this.offline,
    this.localAccountId,
    this.localRecords = const [],
    this.localToday = 0,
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
            (ControllerDashboard c) => c.sharedLedger(points: true),
          );
    final colorScheme = Theme.of(context).colorScheme;
    final records = local
        ? localRecords
        : context.select<ControllerDashboard, List<PointRecordItem>>(
            (m) => m.state.todayPoints,
          );
    final preview = local
        ? (loading: localLoading, failed: localRetry != null)
        : context.select(
            (ControllerDashboard c) => c.ledgerPreviewStatus(true),
          );
    final summary = local
        ? (loading: false, failed: false)
        : context.select(
            (ControllerDashboard c) => (
              loading: c.isLoading(DashboardSection.points),
              failed: c.hasFailed(DashboardSection.points),
            ),
          );
    final hasSelectedAccount = local
        ? localAccountId != null
        : context.select<ControllerDashboard, bool>(
            (m) => m.setting.pointAccountId != null,
          );

    final todayTotal = local
        ? localToday
        : context.select<ControllerDashboard, int>(
            (m) => m.state.todayPointsTotal,
          );
    final pointsTotal = local
        ? null
        : context.select<ControllerDashboard, int>((m) => m.state.pointsTotal);
    final accountId = local
        ? localAccountId
        : context.select<ControllerDashboard, String?>(
            (m) => m.setting.pointAccountId,
          );

    final formatter = _formatters.putIfAbsent(
      loc.localeName,
      () => NumberFormat('#,###', loc.localeName),
    );

    return Card(
      color: colorScheme.brightness == Brightness.dark
          ? colorScheme.surfaceContainerHigh
          : const Color(0xFFEDE6C8),
      elevation: 2,
      child: Padding(
        padding: Insets.all12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardCardHeader(
              icon: Icons.stars,
              title: loc.pointsRecord,
              trailingWidth: isExpanded ? 284 : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isExpanded) ...[
                    IconButton(
                      tooltip: loc.addPointDetail,
                      onPressed: local
                          ? localQuickAdd
                          : context.select<ControllerDashboard, bool>(
                              (c) => c.quickEntry.switchingLedger(points: true),
                            )
                          ? null
                          : () => openHomePointQuickAdd(context),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Gaps.w8,
                    Expanded(
                      child: local
                          ? (localSelector ?? const SizedBox.shrink())
                          : const PointSelectorButton(),
                    ),
                  ],
                  if (!isExpanded && shared != null)
                    Text(loc.ledgerSharedAccount),
                  if (!isExpanded && shared == null)
                    DashboardHeaderSummary(
                      value: formatter.format(todayTotal),
                      tooltip: loc.todayPoints,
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
                  kind: LedgerKind.points,
                  id: shared.id,
                  name: shared.name,
                  snapshot: context.select(
                    (ControllerDashboard c) => c.sharedSummary(points: true),
                  ),
                  onRefresh: () => context
                      .read<ControllerDashboard>()
                      .refreshSharedSummary(points: true),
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
                  kind: RecordStatisticsKind.points,

                  total: pointsTotal,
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
                          section: DashboardSection.points,
                          account: account,
                        );
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text('${loc.retry} · ${loc.todayPoints}'),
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
                            .retryLedgerPreview(points: true),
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
                            formatter.format(record.value),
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
                              points: true,
                            ) !=
                            null ||
                        context
                                .read<ControllerDashboard>()
                                .setting
                                .pointAccountId !=
                            null) {
                      await openHomePointDetails(context);
                    } else if (context.mounted) {
                      context.read<ControllerPageMain>().changePage(
                        PageType.pointsRecord,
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
