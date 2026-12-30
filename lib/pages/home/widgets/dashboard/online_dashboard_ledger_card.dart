import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/account_selector_button.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_ledger_card.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_card_read_status.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_record_navigation.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/point_selector_button.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

class OnlineDashboardLedgerCard extends StatelessWidget {
  const OnlineDashboardLedgerCard({
    super.key,
    required this.points,
    required this.isExpanded,
    required this.onExpansionChanged,
  });

  final bool points, isExpanded;
  final ValueChanged<bool> onExpansionChanged;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ControllerDashboard>();
    final data = context.select(
      (ControllerDashboard c) => (
        state: c.ledgerCard(points: points),
        shared: c.sharedLedger(points: points),
        sharedCard: c.sharedHomeCard(points: points),
        switching: c.quickEntry.switchingLedger(points: points),
      ),
    );
    final state = data.state;
    final shared = data.shared;
    final scope = controller.scopeRevision;
    bool current() => context.mounted && controller.scopeRevision == scope;
    final accountId = state.accountId;
    final sharedId = shared?.id;
    final canOpen = controller.quickEntry.captureLedgerAction(
      points: points,
      readTarget: () => (
        controller.ledgerCard(points: points).accountId,
        controller.sharedLedger(points: points)?.id,
      ),
      isSessionCurrent: current,
    );
    Future<void> refreshShared() async {
      if (current() &&
          controller.sharedLedger(points: points)?.id == sharedId) {
        await controller.refreshSharedSummary(points: points);
      }
    }

    return DashboardLedgerCard(
      key: ValueKey((scope, accountId, sharedId)),
      points: points,
      state: state,
      isExpanded: isExpanded,
      onExpansionChanged: onExpansionChanged,
      selector: points
          ? const PointSelectorButton()
          : const AccountSelectorButton(),
      onQuickAdd: data.switching
          ? null
          : () {
              if (!current()) return;
              unawaited(
                points
                    ? openHomePointQuickAdd(context)
                    : openHomeAccountingQuickAdd(context),
              );
            },
      onOpen: data.switching
          ? null
          : () {
              if (!canOpen()) return;
              if (sharedId != null || accountId != null) {
                unawaited(
                  points
                      ? openHomePointDetails(context)
                      : openHomeAccountingDetails(context),
                );
              } else {
                context.read<ControllerPageMain>().changePage(
                  points ? PageType.pointsRecord : PageType.accountRecords,
                );
              }
            },
      onRetrySummary: () async {
        if (!current() ||
            controller.ledgerCard(points: points).accountId != accountId) {
          return;
        }
        final account = context.read<ModelAuthView>().account;
        if (account != null) {
          await controller.retrySection(
            section: points
                ? DashboardSection.points
                : DashboardSection.accounting,
            account: account,
          );
        }
      },
      onRetryPreview: () async {
        if (current() &&
            controller.ledgerCard(points: points).accountId == accountId) {
          await controller.retryLedgerPreview(points: points);
        }
      },
      totals: state.accountId == null
          ? null
          : WidgetsRecordTotals(
              accountId: state.accountId!,
              kind: points
                  ? RecordStatisticsKind.points
                  : RecordStatisticsKind.accounting,
              currency: points ? null : state.currency,
              total: state.total,
              revision: state.summaryRevision,
              showStatistics: false,
            ),
      sharedStatus: shared == null
          ? null
          : DashboardCardReadStatus(
              key: ValueKey((scope, shared.id)),
              loading: data.sharedCard.loading,
              failed: data.sharedCard.failed,
              hasSnapshot: data.sharedCard.totals != null,
              onRetry: refreshShared,
            ),
      sharedPreview: shared == null
          ? null
          : SharedLedgerHomePreview(
              key: ValueKey((scope, shared.id)),
              kind: points ? LedgerKind.points : LedgerKind.accounting,
              totals: data.sharedCard.totals,
              entries: data.sharedCard.entries,
              onRefresh: refreshShared,
            ),
    );
  }
}
