import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/apps/controller_page_main.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_picker.dart';
import 'package:life_pilot/accounting/model_linked_ledger_picker_account.dart';
import 'package:life_pilot/accounting/widgets_linked_ledger_navigation.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

bool canLinkPointRecord(ControllerPageMain? modules) =>
    modules?.canAccess(PageType.pointsRecord) ?? false;

/// Recheck the grant both on tap and throughout the asynchronous picker flow.
Future<void> openAuthorizedLinkedPointRecord(
  BuildContext context, {
  required String eventId,
  required String eventName,
  required RouteViewScope sourceScope,
}) async {
  final modules = context.read<ControllerPageMain?>();
  if (modules == null) return;
  bool allowed() =>
      context.mounted &&
      sourceScope.isCurrent() &&
      !modules.notifierDisposed &&
      canLinkPointRecord(modules);
  if (!allowed()) return;
  await context.read<ControllerPointRecordList>()._openPointRecord(
    context: context,
    eventId: eventId,
    eventName: eventName,
    isAllowed: allowed,
    changes: Listenable.merge([modules, sourceScope.changes]),
  );
}

/// Navigation and account picker widgets belong to View, not Controller.
extension _PointRecordAccountNavigation on ControllerPointRecordList {
  Future<void> _openPointRecord({
    required BuildContext context,
    required String eventId,
    required String eventName,
    required bool Function() isAllowed,
    required Listenable changes,
  }) async {
    final scope = (
      auth?.currentAccount,
      auth?.preferredStorage,
      auth?.personalDataRevision,
    );
    bool current() =>
        !notifierDisposed &&
        isAllowed() &&
        scope ==
            (
              auth?.currentAccount,
              auth?.preferredStorage,
              auth?.personalDataRevision,
            );
    if (!current()) return;
    final accountService = context.read<ServicePointRecord>();
    await runWithSourceRouteScope(
      context,
      (changes: Listenable.merge([auth, changes, this]), isCurrent: current),
      (routeScope) async {
        final changed = await openLinkedLedgerDetail<ModelPointRecordAccount>(
          context: context,
          scope: routeScope,
          findAccount: () => findAccountByEventId(eventId: eventId),
          pickAccount: () => showLinkedLedgerPicker<ModelPointRecordAccount>(
            context,
            points: true,
            load: loadLinkableAccounts,
            create: (draft) => createLinkedAccount(
              draft.category,
              draft.name,
              eventId: eventId,
            ),
            idOf: (row) => row.id,
            detailsOf: (row) => LinkedLedgerPickerAccount(
              name: row.accountName,
              category: row.category,
            ),
            scope: routeScope,
          ),
          buildDetail: (_, account, markChanged) => PagePointRecordDetail(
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
            dashboard.setting.pointAccountId == changed.id &&
            dashboard.sharedLedger(points: true) == null) {
          await dashboard.refreshPoints(accountId: changed.id);
        }
      },
    );
  }
}
