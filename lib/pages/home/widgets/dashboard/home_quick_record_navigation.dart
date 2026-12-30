import 'package:flutter/material.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_entry_defaults.dart';
import 'package:life_pilot/accounting/page_accounting_detail.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/accounting/model_ledger_account_option.dart';
import 'package:life_pilot/accounting/controller_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/controller_dashboard.dart';
import 'package:life_pilot/pages/home/controller_home_quick_entry.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_account_selector.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/home_quick_account_lookup.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/point_record/controller_point_record_detail.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:provider/provider.dart';

/// Navigation stays in View; discard results from an obsolete user, storage
/// snapshot or account selection before opening a route or refreshing home.
class _HomeRecordScope {
  _HomeRecordScope(this.auth, this.dashboard, {required this.points}) {
    final dataScope = auth.dataScope;
    _isCurrent = ControllerHomeQuickEntry.captureSelection(
      readSelection: () => (
        points
            ? dashboard.setting.pointAccountId
            : dashboard.setting.accountingAccountId,
        dashboard.quickEntry.selectionRevision(points: points),
      ),
      isSessionCurrent: () =>
          !auth.notifierDisposed &&
          !dashboard.notifierDisposed &&
          auth.dataScope == dataScope &&
          !dashboard.quickEntry.switchingLedger(points: points) &&
          dashboard.sharedLedger(points: points) == null,
    );
  }

  final ModelAuthView auth;
  final ControllerDashboard dashboard;
  final bool points;
  late final bool Function() _isCurrent;

  RouteViewScope get routeScope => (
    changes: Listenable.merge([auth, dashboard]),
    isCurrent: () => isCurrent,
  );

  bool get isCurrent => _isCurrent();
}

DashboardAccountOptionPage _accountOptions(
  ModelLedgerAccountOptionPage page,
  LedgerKind kind,
) => DashboardAccountOptionPage(
  rows: [
    for (final row in page.rows)
      DashboardAccountOption(
        id: row.id,
        name: row.name,
        category: row.category,
        sharedKind: row.sharedKind == kind.name ? kind : null,
      ),
  ],
  nextCursor: page.nextCursor,
);

Future<(bool, String)?> _readEntryDefaults(
  BuildContext context,
  _HomeRecordScope scope, {
  required String user,
  required String accountId,
}) async {
  final service =
      context.read<ServiceLedgerEntryDefaults?>() ??
      ServiceLedgerEntryDefaults();
  final resolved = await scope.dashboard.quickEntry.resolveDefaults(
    points: scope.points,
    isCurrent: () => context.mounted && scope.isCurrent,
    read: () async {
      final result = await service.load(
        expectedEmail: user,
        accountingAccountId: scope.points ? null : accountId,
        pointAccountId: scope.points ? accountId : null,
      );
      return scope.points ? result.points : result.accounting;
    },
  );
  if (!context.mounted || !scope.isCurrent || resolved == null) return null;
  if (resolved.unavailable) {
    final loc = AppLocalizations.of(context)!;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(loc.dashboardLoadFailed)));
  }
  return resolved.draft;
}

Future<void> openHomeAccountingQuickAdd(BuildContext context) =>
    context.read<ControllerDashboard>().quickEntry.runForLedger(
      points: false,
      open: () => _openHomeAccountingQuickAdd(context),
    );

Future<void> _openHomeAccountingQuickAdd(BuildContext context) async {
  final shared = context.read<ControllerDashboard>().sharedLedger(
    points: false,
  );
  if (shared != null) {
    await openSharedLedger(
      context,
      kind: LedgerKind.accounting,
      shareId: shared.id,
      name: shared.name,
      proposeOnOpen: true,
    );
    return;
  }
  final dashboard = context.read<ControllerDashboard>();
  final auth = context.read<ModelAuthView>();
  final scope = _HomeRecordScope(auth, dashboard, points: false);
  final selectedId = dashboard.setting.accountingAccountId;
  final user = auth.account;
  if (user == null) return;
  final service = context.read<ServiceAccounting>();
  final choice = selectedId == null
      ? await pickDashboardAccountForEntry(
          context,
          scope: scope.routeScope,
          loadAccounts: ({required search, cursor, selectedId}) async =>
              _accountOptions(
                await service.fetchAccountOptionPage(
                  user: user,
                  search: search,
                  cursor: cursor,
                ),
                LedgerKind.accounting,
              ),
        )
      : null;
  if (!context.mounted || !scope.isCurrent) return;
  if (choice?.sharedKind == LedgerKind.accounting) {
    await openSharedLedger(
      context,
      kind: LedgerKind.accounting,
      shareId: choice!.id,
      name: choice.name,
      proposeOnOpen: true,
      temporaryProposalTarget: true,
    );
    return;
  }
  final accountId = selectedId ?? choice?.id;
  if (accountId == null) return;
  final account = await resolveHomeQuickAccount(
    context,
    scope: scope.routeScope,
    read: () => service.fetchAccountById(user: user, accountId: accountId),
  );
  if (account == null || !context.mounted || !scope.isCurrent) return;

  final defaults = await _readEntryDefaults(
    context,
    scope,
    user: user,
    accountId: accountId,
  );
  if (defaults == null || !context.mounted || !scope.isCurrent) return;
  final controller = ControllerAccountingDetail(
    service: service,
    auth: context.read<ControllerAuth?>(),
    accountId: accountId,
  );
  AccountingPreview? saved;
  try {
    saved = await showAccountingRecordDialog(
      context,
      ModelRecordEntryDefaults.homeAccountingDraft(
        defaults,
        currency: account.currency,
        exchangeRate: account.exchangeRate,
        date: DateTime.now(),
      ),
      defaultCurrency: account.currency,
      isNew: true,
      quickEntry: (account: account.accountName, temporary: selectedId == null),
      scope: scope.routeScope,
      onSave: (record) {
        if (!context.mounted || !scope.isCurrent) {
          throw StateError('Account selection changed');
        }
        return controller.commitRecords([record], reloadDetails: false);
      },
    );
  } finally {
    controller.dispose();
  }
  if (saved != null &&
      context.mounted &&
      scope.isCurrent &&
      selectedId == accountId) {
    await _showHomeEditorFeedback(
      context,
      isCurrent: () =>
          context.mounted &&
          scope.isCurrent &&
          dashboard.setting.accountingAccountId == accountId,
      dashboard: dashboard,
      section: DashboardSection.accounting,
      refresh: () => dashboard.refreshAccounting(accountId: accountId),
    );
  }
}

Future<void> openHomeAccountingDetails(BuildContext context) =>
    context.read<ControllerDashboard>().quickEntry.runForLedger(
      points: false,
      open: () => _openHomeAccountingDetails(context),
    );

Future<void> _openHomeAccountingDetails(BuildContext context) async {
  final dashboard = context.read<ControllerDashboard>();
  final shared = dashboard.sharedLedger(points: false);
  if (shared != null) {
    await openSharedLedger(
      context,
      kind: LedgerKind.accounting,
      shareId: shared.id,
      name: shared.name,
      proposeOnOpen: false,
    );
    return;
  }
  final auth = context.read<ModelAuthView>();
  final scope = _HomeRecordScope(auth, dashboard, points: false);
  final accountId = dashboard.setting.accountingAccountId;
  final user = auth.account;
  if (accountId == null || user == null) return;
  final service = context.read<ServiceAccounting>();
  final account = await resolveHomeQuickAccount(
    context,
    scope: scope.routeScope,
    read: () => service.fetchAccountById(user: user, accountId: accountId),
  );
  if (account == null || !context.mounted || !scope.isCurrent) return;
  var changed = false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PageAccountingDetail(
        service: service,
        account: account,
        onRecordsChanged: () => changed = true,
      ),
    ),
  );
  if (changed && context.mounted && scope.isCurrent) {
    await dashboard.refreshAccounting(accountId: accountId);
  }
}

Future<void> openHomePointQuickAdd(BuildContext context) => context
    .read<ControllerDashboard>()
    .quickEntry
    .runForLedger(points: true, open: () => _openHomePointQuickAdd(context));

Future<void> _openHomePointQuickAdd(BuildContext context) async {
  final shared = context.read<ControllerDashboard>().sharedLedger(points: true);
  if (shared != null) {
    await openSharedLedger(
      context,
      kind: LedgerKind.points,
      shareId: shared.id,
      name: shared.name,
      proposeOnOpen: true,
    );
    return;
  }
  final dashboard = context.read<ControllerDashboard>();
  final auth = context.read<ModelAuthView>();
  final scope = _HomeRecordScope(auth, dashboard, points: true);
  final selectedId = dashboard.setting.pointAccountId;
  final user = auth.account;
  if (user == null) return;
  final service = context.read<ServicePointRecord>();
  final choice = selectedId == null
      ? await pickDashboardAccountForEntry(
          context,
          scope: scope.routeScope,
          loadAccounts: ({required search, cursor, selectedId}) async =>
              _accountOptions(
                await service.fetchAccountOptionPage(
                  user: user,
                  search: search,
                  cursor: cursor,
                ),
                LedgerKind.points,
              ),
          points: true,
        )
      : null;
  if (!context.mounted || !scope.isCurrent) return;
  if (choice?.sharedKind == LedgerKind.points) {
    await openSharedLedger(
      context,
      kind: LedgerKind.points,
      shareId: choice!.id,
      name: choice.name,
      proposeOnOpen: true,
      temporaryProposalTarget: true,
    );
    return;
  }
  final accountId = selectedId ?? choice?.id;
  if (accountId == null) return;
  final account = await resolveHomeQuickAccount(
    context,
    scope: scope.routeScope,
    read: () => service.fetchAccountById(user: user, accountId: accountId),
  );
  if (account == null || !context.mounted || !scope.isCurrent) return;

  final defaults = await _readEntryDefaults(
    context,
    scope,
    user: user,
    accountId: accountId,
  );
  if (defaults == null || !context.mounted || !scope.isCurrent) return;
  final controller = ControllerPointRecordDetail(
    service: service,
    auth: context.read<ControllerAuth?>(),
    accountId: accountId,
  );
  PointRecordPreview? saved;
  try {
    saved = await showPointRecordDialog(
      context,
      ModelRecordEntryDefaults.homePointsDraft(defaults, date: DateTime.now()),
      isNew: true,
      quickEntry: (account: account.accountName, temporary: selectedId == null),
      scope: scope.routeScope,
      onSave: (record) {
        if (!context.mounted || !scope.isCurrent) {
          throw StateError('Account selection changed');
        }
        return controller.commitRecords([record], reloadDetails: false);
      },
    );
  } finally {
    controller.dispose();
  }
  if (saved != null &&
      context.mounted &&
      scope.isCurrent &&
      selectedId == accountId) {
    await _showHomeEditorFeedback(
      context,
      isCurrent: () =>
          context.mounted &&
          scope.isCurrent &&
          dashboard.setting.pointAccountId == accountId,
      dashboard: dashboard,
      section: DashboardSection.points,
      refresh: () => dashboard.refreshPoints(accountId: accountId),
    );
  }
}

Future<void> _showHomeEditorFeedback(
  BuildContext context, {
  required bool Function() isCurrent,
  required ControllerDashboard dashboard,
  required DashboardSection section,
  required Future<void> Function() refresh,
}) => showEditorSaveFeedback(
  context,
  EditorSaveResult(
    issues: () async {
      final issue = await editorSaveReadIssue(
        isCurrent: isCurrent,
        read: () async {
          await refresh();
          return !dashboard.hasFailed(section);
        },
      );
      return [?issue];
    }(),
  ),
  isCurrent: isCurrent,
);

Future<void> openHomePointDetails(BuildContext context) => context
    .read<ControllerDashboard>()
    .quickEntry
    .runForLedger(points: true, open: () => _openHomePointDetails(context));

Future<void> _openHomePointDetails(BuildContext context) async {
  final dashboard = context.read<ControllerDashboard>();
  final shared = dashboard.sharedLedger(points: true);
  if (shared != null) {
    await openSharedLedger(
      context,
      kind: LedgerKind.points,
      shareId: shared.id,
      name: shared.name,
      proposeOnOpen: false,
    );
    return;
  }
  final auth = context.read<ModelAuthView>();
  final scope = _HomeRecordScope(auth, dashboard, points: true);
  final accountId = dashboard.setting.pointAccountId;
  final user = auth.account;
  if (accountId == null || user == null) return;
  final service = context.read<ServicePointRecord>();
  final account = await resolveHomeQuickAccount(
    context,
    scope: scope.routeScope,
    read: () => service.fetchAccountById(user: user, accountId: accountId),
  );
  if (account == null || !context.mounted || !scope.isCurrent) return;
  var changed = false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => PagePointRecordDetail(
        service: service,
        account: account,
        onRecordsChanged: () => changed = true,
      ),
    ),
  );
  if (changed && context.mounted && scope.isCurrent) {
    await dashboard.refreshPoints(accountId: accountId);
  }
}
