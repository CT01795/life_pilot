import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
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
    final existingAccount = await findAccountByEventId(eventId: eventId);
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

    final account =
        existingAccount ??
        await showLinkedLedgerPicker<ModelPointRecordAccount>(
          context,
          points: true,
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
    if (account == null ||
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
        builder: (_) => PagePointRecordDetail(
          service: accountService,
          account: account,
          linkedEvent: ModelLinkedEntryDraft(id: eventId, name: eventName),
        ),
      ),
    );
  }
}
