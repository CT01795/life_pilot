import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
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
    // 1️⃣ 嘗試找對應 eventId 的帳戶
    ModelAccountingAccount? existingAccount = await findAccountByEventId(
      eventId: eventId,
    );

    if (!context.mounted ||
        notifierDisposed ||
        scope !=
            (
              auth?.currentAccount,
              auth?.preferredStorage,
              auth?.personalDataRevision,
            )) {
      return;
    }
    // 2️⃣ 如果存在帳戶 → 直接跳 Accounting 頁
    if (existingAccount != null) {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PageAccountingDetail(
            service: accountService,
            account: existingAccount,
            linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
          ),
        ),
      );
      return;
    }

    // 3️⃣ 如果不存在 → 顯示帳戶選擇 Dialog
    final selectedAccount =
        await showLinkedLedgerPicker<ModelAccountingAccount>(
          context,
          points: false,
          load: loadLinkableAccounts,
          create: (category, name) =>
              createLinkedAccount(category, name, eventId: eventId),
          idOf: (row) => row.id,
          nameOf: (row) => row.accountName,
          isCurrent: () =>
              !notifierDisposed &&
              scope ==
                  (
                    auth?.currentAccount,
                    auth?.preferredStorage,
                    auth?.personalDataRevision,
                  ),
          lease: auth,
        );
    if (selectedAccount == null ||
        !context.mounted ||
        notifierDisposed ||
        scope !=
            (
              auth?.currentAccount,
              auth?.preferredStorage,
              auth?.personalDataRevision,
            )) {
      return;
    }

    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PageAccountingDetail(
          service: accountService,
          account: selectedAccount,
          linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
        ),
      ),
    );
  }
}
