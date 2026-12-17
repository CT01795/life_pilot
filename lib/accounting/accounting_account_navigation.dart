import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/accounting/controller_accounting_list.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';

/// Navigation and account picker widgets belong to View, not Controller.
extension AccountingAccountNavigation on ControllerAccountingList {
  // 共用方法：點 Accounting
  /*先找帳戶是否存在, 如果存在進入明細; 如果不存在, 就要先選擇帳戶*/
  Future<void> handleAccounting({
    required BuildContext context,
    required String eventId,
    String eventName = '',
  }) async {
    final accountService = context.read<ServiceAccounting>();
    final scope = (
      auth?.currentAccount,
      auth?.preferredStorage,
      auth?.personalDataRevision,
    );
    bool current() =>
        !notifierDisposed &&
        scope ==
            (
              auth?.currentAccount,
              auth?.preferredStorage,
              auth?.personalDataRevision,
            );
    final routeScope = (
      changes: Listenable.merge([auth, this]),
      isCurrent: current,
    );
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
        nameOf: (row) => row.accountName,
        scope: routeScope,
      ),
      buildDetail: (_, account, markChanged) => PageAccountingDetail(
        service: accountService,
        account: account,
        onRecordsChanged: markChanged,
        linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
      ),
    );
    if (changed == null || !context.mounted || !current()) return;
    final dashboard = context.read<ControllerDashboard?>();
    if (dashboard != null &&
        dashboard.setting.accountingAccountId == changed.id &&
        dashboard.sharedLedger(points: false) == null) {
      await dashboard.refreshAccounting(accountId: changed.id);
    }
  }
}
