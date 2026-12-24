import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:provider/provider.dart';

class PointSelectorButton extends StatelessWidget {
  const PointSelectorButton({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final shared = context.select(
      (ControllerDashboard c) => c.sharedLedger(points: true),
    );
    final accountName = context.select<ControllerDashboard, String?>(
      (dashboard) => dashboard.setting.pointAccountName,
    );
    final accountId = context.select<ControllerDashboard, String?>(
      (dashboard) => dashboard.setting.pointAccountId,
    );
    final dashboard = context.read<ControllerDashboard>();
    final auth = context.watch<ModelAuthView>();
    final controller = context.read<ControllerAuth?>();

    return DashboardAccountSelector(
      captureScope: controller == null
          ? null
          : () => capturePersonalDataRouteScope(controller),
      onSharedChanged: (option) => dashboard.changeHomeLedgerSelection(
        points: true,
        save: () => dashboard.selectSharedLedger(
          points: true,
          selection: (id: option.id, name: option.name),
        ),
      ),
      icon: Icons.stars,
      points: true,
      selectedAccountId: shared?.id ?? accountId,
      selectedSharedKind: shared == null ? null : LedgerKind.points,
      selectedAccountName: shared == null
          ? accountName
          : '${shared.name} · ${loc.ledgerSharedAccount}',
      accountPageLabel: loc.pointsRecord,
      loadAccounts: ({required search, cursor, selectedId}) async {
        final page = await context
            .read<ServicePointRecord>()
            .fetchAccountOptionPage(
              user: auth.account ?? '',
              search: search,
              cursor: cursor,
              selectedId: selectedId,
            );
        return DashboardAccountOptionPage(
          rows: page.rows
              .map(
                (account) => DashboardAccountOption(
                  id: account.id,
                  name: account.name,
                  category: account.category,
                  sharedKind: account.sharedKind == 'points'
                      ? LedgerKind.points
                      : null,
                ),
              )
              .toList(growable: false),
          nextCursor: page.nextCursor,
        );
      },
      onChanged: (selected) => dashboard.changeHomeLedgerSelection(
        points: true,
        save: () async {
          final user = auth.account;
          final scope = auth.dataScope;
          if (user == null) return;
          await dashboard.changePointAccount(
            account: user,
            accountId: selected?.id,
            accountName: selected?.name,
          );
          if (!context.mounted ||
              auth.dataScope != scope ||
              controller?.accountVerificationBlocked == true) {
            return;
          }
          await dashboard.selectSharedLedger(points: true, selection: null);
        },
      ),
      onOpenAccountPage: () =>
          context.read<ControllerPageMain>().changePage(PageType.pointsRecord),
    );
  }
}
