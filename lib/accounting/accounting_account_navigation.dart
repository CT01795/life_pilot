import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/model_linked_ledger_picker_account.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

/// Navigation and account picker widgets belong to View, not Controller.
extension AccountingAccountNavigation on ControllerAccountingList {
  // 共用方法：點 Accounting
  /*先找帳戶是否存在, 如果存在進入明細; 如果不存在, 就要先選擇帳戶*/
  Future<void> handleAccounting({
    required BuildContext context,
    required String eventId,
    required RouteViewScope sourceScope,
    String eventName = '',
  }) async {
    final accountService = context.read<ServiceAccounting>();
    final scope = (
      auth?.currentAccount,
      auth?.preferredStorage,
      auth?.personalDataRevision,
    );
    bool current() =>
        sourceScope.isCurrent() &&
        !notifierDisposed &&
        scope ==
            (
              auth?.currentAccount,
              auth?.preferredStorage,
              auth?.personalDataRevision,
            );
    await runWithSourceRouteScope(
      context,
      (
        changes: Listenable.merge([auth, this, sourceScope.changes]),
        isCurrent: current,
      ),
      (routeScope) async {
        final changed = await openLinkedLedgerDetail<ModelAccountingAccount>(
          context: context,
          scope: routeScope,
          findAccount: () => findAccountByEventId(eventId: eventId),
          pickAccount: () => showLinkedLedgerPicker<ModelAccountingAccount>(
            context,
            points: false,
            currency: ControllerAccountingList.defaultAccountCurrency,
            load: loadLinkableAccounts,
            create: (draft) => createLinkedAccount(
              draft.category,
              draft.name,
              currency: draft.currency!,
              eventId: eventId,
            ),
            idOf: (row) => row.id,
            detailsOf: (row) => LinkedLedgerPickerAccount(
              name: row.accountName,
              category: row.category,
              currency: row.currency,
            ),
            scope: routeScope,
          ),
          buildDetail: (_, account, markChanged) => PageAccountingDetail(
            service: accountService,
            account: account,
            onRecordsChanged: markChanged,
            linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
          ),
        );
        if (changed == null || !context.mounted || !routeScope.isCurrent()) {
          return;
        }
        final dashboard = context.read<ControllerDashboard?>();
        if (dashboard != null &&
            dashboard.setting.accountingAccountId == changed.id &&
            dashboard.sharedLedger(points: false) == null) {
          await dashboard.refreshAccounting(accountId: changed.id);
        }
      },
    );
  }
}
