import 'package:flutter/material.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_overview.dart';
import 'package:life_pilot/accounting/repository_account_image.dart';
import 'package:life_pilot/accounting/widgets_account_image_tile.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_card.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_category_bar.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/accounting/page_ledger_sharing.dart';
import 'package:life_pilot/accounting/service_ledger_sharing.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/point_record/controller_point_record_list.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/page_point_record_detail.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/utils/widgets/widgets_account_search_field.dart';

class PagePointRecord extends StatelessWidget {
  const PagePointRecord({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: ServicePointRecord()),
        ChangeNotifierProxyProvider2<
          ServicePointRecord,
          ControllerAuth,
          ControllerPointRecordList
        >(
          create: (context) => ControllerPointRecordList(
            service: context.read<ServicePointRecord>(),
            auth: context.read<ControllerAuth>(),
          ),
          update: (_, service, auth, controller) {
            controller ??= ControllerPointRecordList(
              service: service,
              auth: auth,
            );
            controller.updateAuth(auth, notify: false);
            return controller;
          },
        ),
      ],
      child: const _PagePointRecordBody(),
    );
  }
}

class _PagePointRecordBody extends StatefulWidget {
  const _PagePointRecordBody();

  @override
  State<_PagePointRecordBody> createState() => _PagePointRecordState();
}

class _PagePointRecordState extends State<_PagePointRecordBody> {
  final TextEditingController _accountSearchController =
      TextEditingController();
  bool _didLoadInitialData = false;

  @override
  void dispose() {
    _accountSearchController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoadInitialData) return;
    _didLoadInitialData = true;
    final controller = context.read<ControllerPointRecordList>();
    // 延後到 build 完成再呼叫
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await controller.setCategory(AccountCategory.personal.name);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBody(),
      bottomNavigationBar: Selector<ControllerPointRecordList, String>(
        selector: (_, controller) => controller.category,
        builder: (context, category, _) => WidgetsLedgerAccountCategoryBar(
          category: ModelLedgerAccountCategory.normalize(category),
          points: true,
          onChanged: (value) =>
              context.read<ControllerPointRecordList>().setCategory(value.name),
        ),
      ),
      floatingActionButton: LedgerAccountAddButton(
        points: true,
        onPressed: () => _showAddDialog(context),
      ),
    );
  }

  Widget _buildBody() {
    final scope = context.watch<ModelAuthView?>()?.dataScope;
    final owner = scope?.account;
    return Consumer<ControllerPointRecordList>(
      builder: (context, controller, _) {
        final accounts = controller.accounts;
        final showShares =
            owner != null &&
            scope?.storage.name == 'cloud' &&
            (!controller.isLoading || accounts.isNotEmpty) &&
            controller.searchQuery.isEmpty;
        final sharedOffset = showShares ? 1 : 0;
        final contentCount = accounts.length + sharedOffset;
        return WidgetsLedgerAccountOverview(
          search: WidgetsAccountSearchField(
            controller: _accountSearchController,
            hintText: AppLocalizations.of(context)!.accountName,
            onChanged: controller.updateSearchQueryDebounced,
            onClear: () => controller.applySearchQuery(''),
          ),
          loading: controller.isLoading,
          failed: controller.loadError != null,
          onRetry: () => controller.loadAccounts(),
          itemCount: contentCount,
          footer: controller.accountFooter,
          onLoadMore: controller.loadMoreAccounts,
          itemBuilder: (context, index) {
            if (showShares && index == 0) {
              return SharedLedgerOverview(
                key: ValueKey(owner),
                kind: LedgerKind.points,
              );
            }
            final account = accounts[index - sharedOffset];
            return _AccountCard(
              key: ValueKey(account.id),
              accountId: account.id,
            );
          },
        );
      },
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final controller = context.read<ControllerPointRecordList>();
    final auth = context.read<ModelAuthView>();
    final scope = auth.dataScope;
    final routeScope = capturePersonalDataRouteScope(
      context.read<ControllerAuth>(),
    );
    final saved = await showProtectedDialog<bool>(
      context: context,
      scope: routeScope,
      builder: (_) => WidgetsLedgerAccountForm(
        isPoints: true,
        category: ModelLedgerAccountCategory.normalize(controller.category),
        editCategory: true,
        onSave: (draft) async {
          if (!context.mounted ||
              auth.dataScope != scope ||
              !routeScope.isCurrent()) {
            throw StateError('Account scope changed');
          }
          await controller.createAccount(
            name: draft.name,
            accountCategory: draft.category,
          );
        },
      ),
    );
    if (mounted &&
        saved == true &&
        auth.dataScope == scope &&
        controller.searchQuery.isEmpty) {
      _accountSearchController.clear();
    }
  }
}

class _AccountCard extends StatelessWidget {
  final String accountId;

  const _AccountCard({super.key, required this.accountId});

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ControllerPointRecordList>();
    final auth = context.watch<ModelAuthView>();
    final loc = AppLocalizations.of(context)!;
    return Selector<ControllerPointRecordList, ModelPointRecordAccount?>(
      selector: (_, c) => c.getAccountById(accountId),
      shouldRebuild: (prev, next) {
        if (prev == null && next == null) return false;
        if (prev == null || next == null) return true;
        return !identical(prev, next) ||
            prev.points != next.points ||
            prev.masterGraphUrl != next.masterGraphUrl;
      },
      builder: (context, account, _) {
        if (account == null) {
          return const SizedBox.shrink();
          // 或 return Center(child: CircularProgressIndicator());
        }
        final session = context.read<ControllerAuth>();
        final dataScope = capturePersonalDataRouteScope(session);
        final accountRevision = session.accountScopeRevision;
        final imageScope = (
          changes: Listenable.merge([dataScope.changes, session.offline]),
          isCurrent: () =>
              dataScope.isCurrent() &&
              session.accountScopeRevision == accountRevision &&
              !session.isOfflineUnlocked,
        );
        final storage = auth.dataScope.storage;

        return WidgetsLedgerAccountCard(
          title: account.accountName == auth.account
              ? loc.accountDefault
              : account.accountName,
          onOpen: () async {
            var recordsChanged = false;
            await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => PagePointRecordDetail(
                  service: context.read<ServicePointRecord>(),
                  account: account,
                  onRecordsChanged: () => recordsChanged = true,
                ),
              ),
            );
            if (context.mounted && recordsChanged) {
              await controller.refreshAccount(account.id);
            }
          },
          image: AccountImageTile(
            previewScope: imageScope,
            name: account.accountName,
            imageBytes: account.masterGraphUrl,
            loadThumbnail: () => const RepositoryAccountImage().read(
              table: TableNames.pointRecordAccount,
              accountId: account.id,
              owner: auth.account ?? '',
              thumbnail: true,
              storage: storage,
              isCurrent: imageScope.isCurrent,
            ),
            loadImage: () => const RepositoryAccountImage().read(
              table: TableNames.pointRecordAccount,
              accountId: account.id,
              owner: auth.account ?? '',
              storage: storage,
              isCurrent: imageScope.isCurrent,
            ),
            changeImage: () async {
              final scope = auth.dataScope;
              await runLedgerAccountImageChange(
                isCurrent: () => context.mounted && auth.dataScope == scope,
                save: (picked) => context
                    .read<ControllerPointRecordList>()
                    .updateAccountImage(account.id, picked),
              );
            },
          ),
          totals: WidgetsRecordTotals(
            accountId: account.id,
            accountName: account.accountName,
            kind: RecordStatisticsKind.points,

            total: account.points,
            revision: account,
          ),
          belowTotals: auth.dataScope.storage.name == 'cloud'
              ? LedgerReviewButton(
                  kind: LedgerKind.points,
                  accountId: account.id,
                  pagePendingCount: account.pendingProposalCount,
                  onApproved: () => controller.refreshAccount(account.id),
                )
              : null,
          actions: [
            LedgerAccountEditButton(
              onPressed: () {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                final controller = context.read<ControllerPointRecordList>();
                showLedgerAccountIdentityEditor(
                  context,
                  name: account.accountName,
                  category: account.category,
                  points: true,
                  scope: routeScope,
                  onSave: (draft) {
                    if (auth.dataScope != scope || !routeScope.isCurrent()) {
                      throw StateError('Account scope changed');
                    }
                    return controller.editAccount(
                      accountId: account.id,
                      name: draft.name,
                      category: draft.category,
                    );
                  },
                );
              },
            ),
            if (auth.dataScope.storage.name == 'cloud')
              LedgerSharingButton(
                kind: LedgerKind.points,
                accountId: account.id,
              ),
            // ===== 刪除 =====
            IconButton(
              tooltip: loc.delete,
              icon: const Icon(Icons.delete),
              color: Colors.redAccent,
              onPressed: () async {
                final scope = auth.dataScope;
                final routeScope = capturePersonalDataRouteScope(
                  context.read<ControllerAuth>(),
                );
                await runLedgerAccountDeletion(
                  context,
                  name: account.accountName,
                  scope: (
                    changes: Listenable.merge([auth, routeScope.changes]),
                    isCurrent: () =>
                        auth.dataScope == scope && routeScope.isCurrent(),
                  ),
                  remove: () => controller.deleteAccount(accountId: account.id),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
