import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/service_point_record.dart';

/// Navigation and account picker widgets belong to View, not Controller.
extension PointRecordAccountNavigation on ControllerPointRecordList {
  Future<void> handlePointRecord({
    required BuildContext context,
    required String eventId,
    String eventName = '',
  }) async {
    final accountService = context.read<ServicePointRecord>();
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
    final changed = await openLinkedLedgerDetail<ModelPointRecordAccount>(
      context: context,
      isCurrent: current,
      findAccount: () => findAccountByEventId(eventId: eventId),
      pickAccount: () => showLinkedLedgerPicker<ModelPointRecordAccount>(
        context,
        points: true,
        load: loadLinkableAccounts,
        create: (draft) =>
            createLinkedAccount(draft.category, draft.name, eventId: eventId),
        idOf: (row) => row.id,
        nameOf: (row) => row.accountName,
        isCurrent: current,
        lease: auth,
      ),
      buildDetail: (_, account, markChanged) => PagePointRecordDetail(
        service: accountService,
        account: account,
        onRecordsChanged: markChanged,
        linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
      ),
    );
    if (changed == null || !context.mounted || !current()) return;
    final dashboard = context.read<ControllerDashboard?>();
    if (dashboard != null &&
        dashboard.setting.pointAccountId == changed.id &&
        dashboard.sharedLedger(points: true) == null) {
      await dashboard.refreshPoints(accountId: changed.id);
    }
  }
}
