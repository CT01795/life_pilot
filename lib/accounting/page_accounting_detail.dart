import 'dart:async';

import 'package:life_pilot/record_statistics/widgets_ledger_record_sliver.dart';
import 'package:life_pilot/record_statistics/widgets_ledger_detail_header.dart';
import 'package:life_pilot/record_statistics/model_linked_entry_draft.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_list_viewport.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_detail_app_bar.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_record_tile.dart';
import 'package:life_pilot/record_statistics/widgets_record_totals.dart';
import 'package:life_pilot/record_statistics/model_record_statistics.dart';
import 'package:life_pilot/record_statistics/controller_ledger_filters.dart';
import 'package:life_pilot/record_statistics/model_ledger_entry_date.dart';
import 'package:life_pilot/record_statistics/controller_ledger_entry_opening.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/accounting/controller_accounting_detail.dart';
import 'package:life_pilot/accounting/model_accounting_detail.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/utils/controller_speech.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/accounting/model_accounting_account.dart';
import 'package:life_pilot/accounting/model_accounting_preview.dart';
import 'package:life_pilot/utils/service/service_speech.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/accounting/widgets_accounting_record_dialog.dart';
import 'package:life_pilot/accounting/service_accounting.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_record_preview_tile.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';

class PageAccountingDetail extends StatelessWidget {
  final ModelAccountingAccount account;
  final ServiceAccounting service;
  final VoidCallback? onRecordsChanged;
  final ModelLinkedEntryDraft? linkedEvent;
  const PageAccountingDetail({
    super.key,
    required this.service,
    required this.account,
    this.onRecordsChanged,
    this.linkedEvent,
  });

  @override
  Widget build(BuildContext context) {
    return WidgetsPersonalDataRouteScope(
      child: MultiProvider(
        providers: [
          ChangeNotifierProxyProvider<
            ControllerAuth,
            ControllerAccountingDetail
          >(
            create: (context) => ControllerAccountingDetail(
              service: service,
              auth: context.read<ControllerAuth>(),
              accountId: account.id,
              onRecordsChanged: onRecordsChanged,
            ),
            update: (_, auth, controller) {
              controller ??= ControllerAccountingDetail(
                service: service,
                auth: auth,
                accountId: account.id,
                onRecordsChanged: onRecordsChanged,
              );
              controller.updateAuth(auth, notify: false);
              return controller;
            },
          ),
          Provider<ControllerSpeech>(create: (_) => ControllerSpeech()),
          Provider<ServiceSpeech>(create: (_) => ServiceSpeech()),
        ],
        child: _PageAccountingDetailView(account, linkedEvent),
      ),
    );
  }
}

class _PageAccountingDetailView extends StatefulWidget {
  final ModelAccountingAccount account;
  final ModelLinkedEntryDraft? linkedEvent;
  const _PageAccountingDetailView(this.account, this.linkedEvent);

  @override
  State<_PageAccountingDetailView> createState() =>
      _PageAccountingDetailViewState();
}

class _PageAccountingDetailViewState extends State<_PageAccountingDetailView> {
  late ServiceSpeech _speechService;
  final TextEditingController _speechTextController = TextEditingController();
  final TextEditingController _recordSearchController = TextEditingController();
  final _newRecordDate = ModelLedgerEntryDate();
  final _entryOpening = ControllerLedgerEntryOpening();
  final _filters = ControllerLedgerFilters();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<ControllerAccountingDetail>();
      controller.currentCurrency = widget.account.currency;
      _applyExplorer();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _speechService = context.read<ServiceSpeech>();
  }

  @override
  void dispose() {
    _speechService.stopListening();
    _speechTextController.dispose();
    _filters.cancelPending();
    _recordSearchController.dispose();
    super.dispose();
  }

  void _applyExplorer() {
    final controller = context.read<ControllerAccountingDetail>();
    final loc = AppLocalizations.of(context)!;
    unawaited(
      controller.explore(
        _filters.query(
          categories: RecordCategories.accounting,
          label: (key) => RecordCategories.label(loc, key),
          currency: controller.currentCurrency ?? widget.account.currency,
        ),
      ),
    );
  }

  void _changeExplorerKeyword(String text) =>
      _filters.debounce(text, _applyExplorer);

  Future<bool?> showVoiceConfirmDialog(
    BuildContext context,
    List<AccountingPreview> previews,
  ) {
    final loc = AppLocalizations.of(context)!;
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setState) {
            final isValid = previews.every(
              (p) => p.value != 0 && p.description.trim().isNotEmpty,
            );
            return AlertDialog(
              scrollable: true,
              title: Text(loc.recordPleaseConfirm),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(previews.length, (index) {
                  final p = previews[index];
                  final recordDate = p.date ?? _newRecordDate.value;
                  final category = RecordCategories.label(
                    loc,
                    p.primaryCategory,
                  );
                  final dateText = DateFormat.yMd(
                    Localizations.localeOf(context).toString(),
                  ).format(recordDate);
                  final timeText = MaterialLocalizations.of(
                    context,
                  ).formatTimeOfDay(TimeOfDay.fromDateTime(recordDate));
                  return WidgetsRecordPreviewTile(
                    onTap: () async {
                      // 點整個 ListTile 都能編輯
                      final updated = await _showEditDetailDialog(context, p);
                      if (updated != null) {
                        setState(() {
                          previews[index] = updated;
                        });
                      }
                    },
                    title: Row(
                      children: [
                        Expanded(child: Text(p.description)),
                        Gaps.w8,
                        Text(
                          '${p.value >= 0 ? '+' : ''}${p.value} ${p.currency}',
                          style: TextStyle(
                            color: p.value >= 0 ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      '$category\n${loc.recordDate}: $dateText · '
                      '${loc.recordTime}: $timeText',
                    ),
                  );
                }),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(loc.cancel),
                ),
                ElevatedButton(
                  onPressed: isValid
                      ? () => Navigator.pop(context, true)
                      : null,
                  child: Text(loc.confirm),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ControllerAccountingDetail>();
    final account = widget.account;
    final visibleRecords = controller.todayRecords;
    return Scaffold(
      appBar: WidgetsLedgerDetailAppBar(
        accountName: account.accountName,
        onBack: () => Navigator.pop(context),
      ),
      body: WidgetsLedgerListViewport(
        key: ValueKey(controller.viewportRevision),
        slivers: [
          SliverToBoxAdapter(
            child: WidgetsLedgerDetailHeader(
              linkedSource: switch (widget.linkedEvent) {
                final event? => (
                  event: event,
                  accountName: account.accountName,
                ),
                null => null,
              },
              usage: const SubscriptionUsageBanner(
                resource: 'accounting_detail',
              ),
              summary: _buildSummary(account, controller),
              periodSummary: WidgetsLedgerPeriodSummary(
                points: false,
                totals: controller.explorerTotals,
                currency: controller.currentCurrency ?? account.currency,
              ),
              datePicker: WidgetsRecordDateTimePicker(
                value: _newRecordDate.value,
                enabled: !_entryOpening.isOpening,
                onChanged: (value) {
                  if (!_entryOpening.isOpening) {
                    setState(() => _newRecordDate.select(value));
                  }
                },
              ),
              onManualEntry: () => _addManualRecord(context, controller),
              openingManualEntry: _entryOpening.isOpening,
              voiceAction: _buildMicButton(context, controller),
              filters: _buildRecordExplorer(),
              loading: controller.isLoading,
              failed: controller.explorerError != null,
              empty: visibleRecords.isEmpty,
              filtered: _filters.hasFilters,
              onRetry: controller.retryExplorer,
            ),
          ),
          _buildTodayList(controller, visibleRecords),
        ],
      ),
    );
  }

  Widget _buildRecordExplorer() {
    return WidgetsLedgerRecordFilters(
      searchController: _recordSearchController,
      points: false,
      category: _filters.category,
      direction: _filters.positive,
      fromDay: _filters.fromDay,
      throughDay: _filters.throughDay,
      onDatesSelected: (start, end) =>
          _filters.selectDates(start, end, _applyExplorer),
      onClearAll: () => _filters.clearAll(_applyExplorer),
      captureScope: () {
        final account = widget.account.id;
        final session = capturePersonalDataRouteScope(
          context.read<ControllerAuth>(),
        );
        final controller = context.read<ControllerAccountingDetail>();
        final current = controller.captureWriteScope();
        return (
          changes: Listenable.merge([session.changes, controller]),
          isCurrent: () =>
              mounted &&
              widget.account.id == account &&
              session.isCurrent() &&
              current(),
        );
      },
      onDirectionSelected: (value) =>
          _filters.selectDirection(value, _applyExplorer),
      onSearchChanged: _changeExplorerKeyword,
      onCategorySelected: (value) =>
          _filters.selectCategory(value, _applyExplorer),
    );
  }

  Widget _buildSummary(
    ModelAccountingAccount account,
    ControllerAccountingDetail controller,
  ) => WidgetsRecordTotals(
    accountId: account.id,
    accountName: account.accountName,
    kind: RecordStatisticsKind.accounting,
    currency: controller.currentCurrency ?? account.currency,
    total: controller.total ?? account.balance,
    revision: controller.recordsRevision,
  );

  Widget _buildTodayList(
    ControllerAccountingDetail controller,
    List<ModelAccountingDetail> visibleRecords,
  ) {
    return WidgetsLedgerRecordSliver(
      recordCount: visibleRecords.length,
      recordIdAt: (index) => visibleRecords[index].id,
      groupAt: (index) {
        final record = visibleRecords[index];
        return ledgerRecordDayGroup(record.date, record.primaryCategory);
      },
      footer: controller.pageFooter,
      onLoadMore: controller.loadMore,
      recordBuilder: (context, index, expanded, toggle) {
        final record = visibleRecords[index];
        final display = LedgerRecordTileData(
          id: record.id,
          description: record.description,
          date: record.date,
          primaryCategory: record.primaryCategory,
          secondaryCategory: record.secondaryCategory,
          value: record.value,
          points: false,
          currency: record.currency,
        );
        return WidgetsLedgerRecordTile.fromData(
          key: ValueKey(record.id),
          data: display,
          expanded: expanded,
          onToggle: toggle,
          onDelete: () => _deleteRecord(controller, display),
          onEdit: () async {
            final isCurrent = controller.captureWriteScope();
            await _showEditDetailDialog(
              context,
              AccountingPreview(
                id: record.id,
                description: record.description,
                value: record.value,
                currency: record.currency,
                exchangeRate: null,
                date: record.localTime,
                primaryCategory: record.primaryCategory,
                secondaryCategory: record.secondaryCategory,
              ),
              onSave: (updated) async {
                if (!isCurrent()) throw StateError('Record scope changed');
                await controller.updateAccountingDetail(
                  updated,
                  reloadDetails: false,
                );
                return controller.editorFeedbackAfterSave(updated);
              },
            );
          },
        );
      },
    );
  }

  Future<void> _deleteRecord(
    ControllerAccountingDetail controller,
    LedgerRecordTileData record,
  ) async {
    final loc = AppLocalizations.of(context)!;
    final scope = inheritRouteViewScope(
      context,
      capturePersonalDataRouteScope(context.read<ControllerAuth>()),
    );
    final current = controller.captureWriteScope();
    await runLedgerRecordDeletion(
      context,
      record: record,
      accountName: widget.account.accountName,
      scope: (
        changes: Listenable.merge([scope.changes, controller]),
        isCurrent: () => scope.isCurrent() && current(),
      ),
      remove: () => controller.deleteAccountingDetail(record.id),
      errorMessage: (error) => subscriptionErrorMessage(loc, error),
    );
  }

  Widget _buildMicButton(
    BuildContext context,
    ControllerAccountingDetail controller,
  ) {
    final loc = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 麥克風按鈕
                    FloatingActionButton(
                      tooltip: loc.accountingSpeechExample,
                      child: const Icon(Icons.mic_rounded, size: 30),
                      onPressed: () async {
                        final speechController = context
                            .read<ControllerSpeech>();
                        final text = await speechController
                            .recordAndTranscribe();
                        if (text.isNotEmpty) {
                          setState(() {
                            _speechTextController.text = text;
                          });
                        }
                      },
                    ),
                    Gaps.w12,
                    // 可編輯文字欄位
                    Expanded(
                      child: TextField(
                        controller: _speechTextController,
                        decoration: InputDecoration(
                          border: const OutlineInputBorder(),
                          hintText: loc.accountingSpeechHint,
                          alignLabelWithHint: true,
                        ),
                        keyboardType: TextInputType.multiline,
                        textInputAction: TextInputAction.newline,
                        minLines: 2,
                        maxLines: null,
                      ),
                    ),
                  ],
                ),
                Gaps.h12,
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    icon: const Icon(Icons.send_rounded),
                    onPressed: () async {
                      final latest = controller.explorerLatest;
                      final List<AccountingPreview> previews;
                      try {
                        previews = controller.parseFromSpeech(
                          _speechTextController.text,
                          latest?.currency ??
                              controller.currentCurrency ??
                              widget.account.currency,
                          null,
                        );
                      } on FormatException {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(loc.recordTextInvalid)),
                        );
                        return;
                      }
                      for (final preview in previews) {
                        preview.eventId = widget.linkedEvent?.id;
                        preview.date = _newRecordDate.value;
                        preview.primaryCategory =
                            latest?.primaryCategory ??
                            RecordCategories.uncategorized;
                        preview.secondaryCategory = latest?.secondaryCategory;
                      }
                      if (previews.isEmpty) return;
                      final confirmed = await showVoiceConfirmDialog(
                        context,
                        previews,
                      );
                      if (confirmed != true) return;
                      try {
                        await controller.commitRecords(previews);
                      } catch (error) {
                        if (!context.mounted) return;
                        final message = subscriptionErrorMessage(loc, error);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              message.isEmpty ? loc.unknownError : message,
                            ),
                          ),
                        );
                        return;
                      }

                      // 清空輸入框
                      setState(() {
                        _speechTextController.clear();
                        _newRecordDate.didSave(created: true);
                      });
                    },
                    label: Text(
                      loc.recordSubmit,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addManualRecord(
    BuildContext context,
    ControllerAccountingDetail controller,
  ) async {
    final isCurrent = controller.captureWriteScope();
    if (!isCurrent()) return;
    final date = _entryOpening.begin(_newRecordDate.value);
    if (date == null) return;
    setState(() {});
    try {
      ModelAccountingDetail? latest;
      try {
        latest = await controller.readManualEntryDefaults();
      } catch (_) {
        if (!context.mounted || !isCurrent()) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.dashboardLoadFailed),
          ),
        );
      }
      if (!context.mounted || !isCurrent()) return;
      final draft = ModelRecordEntryDefaults.accountingDraft(
        description: widget.linkedEvent?.name ?? '',
        value: latest?.value,
        currency:
            latest?.currency ??
            controller.currentCurrency ??
            widget.account.currency,
        eventId: widget.linkedEvent?.id,
        date: date,
        primaryCategory: latest?.primaryCategory,
        secondaryCategory: latest?.secondaryCategory,
      );
      final record = await _showEditDetailDialog(
        context,
        draft,
        isNew: true,
        onSave: (record) async {
          if (!isCurrent()) throw StateError('Record scope changed');
          await controller.commitRecords([record], reloadDetails: false);
          return controller.editorFeedbackAfterSave(record);
        },
      );
      if (record == null || !mounted || !isCurrent()) return;
      setState(() => _newRecordDate.didSave(created: true));
    } finally {
      _entryOpening.finish();
      if (mounted) setState(() {});
    }
  }

  // 回傳修改後的 AccountingPreview，取消則回傳 null
  Future<AccountingPreview?> _showEditDetailDialog(
    BuildContext context,
    AccountingPreview record, {
    bool isNew = false,
    Future<EditorSaveResult> Function(AccountingPreview)? onSave,
  }) async {
    final scope = inheritRouteViewScope(
      context,
      capturePersonalDataRouteScope(context.read<ControllerAuth>()),
    );
    EditorSaveResult? feedback;
    final saved = await showAccountingRecordDialog(
      context,
      record,
      isNew: isNew,
      defaultCurrency: widget.account.currency,
      accountCurrency:
          context.read<ControllerAccountingDetail>().currentCurrency ??
          widget.account.currency,
      scope: scope,
      onSave: onSave == null
          ? null
          : (record) async {
              if (!scope.isCurrent()) throw StateError('Record scope changed');
              feedback = await onSave(record);
            },
    );
    if (saved != null && feedback != null && mounted) {
      unawaited(
        showEditorSaveFeedback(
          this.context,
          feedback!,
          isCurrent: () => mounted && scope.isCurrent(),
        ),
      );
    }
    return saved;
  }
}
