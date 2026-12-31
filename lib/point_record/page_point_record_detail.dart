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
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/accounting/widgets_ledger_account_actions.dart';
import 'package:life_pilot/utils/controller_speech.dart';
import 'package:life_pilot/point_record/controller_point_record_detail.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/point_record/model_point_record_account.dart';
import 'package:life_pilot/point_record/model_point_record_detail.dart';
import 'package:life_pilot/point_record/model_point_record_preview.dart';
import 'package:life_pilot/utils/service/service_speech.dart';
import 'package:life_pilot/point_record/service_point_record.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/model_record_entry_defaults.dart';
import 'package:life_pilot/point_record/widgets_point_record_record_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_record_explorer.dart';
import 'package:life_pilot/utils/widgets/widgets_record_input.dart';
import 'package:life_pilot/utils/widgets/widgets_record_preview_tile.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';

class PagePointRecordDetail extends StatelessWidget {
  final ModelPointRecordAccount account;
  final ServicePointRecord service;
  final VoidCallback? onRecordsChanged;
  final ModelLinkedEntryDraft? linkedEvent;

  const PagePointRecordDetail({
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
            ControllerPointRecordDetail
          >(
            create: (context) => ControllerPointRecordDetail(
              service: service,
              auth: context.read<ControllerAuth>(),
              accountId: account.id,
              onRecordsChanged: onRecordsChanged,
            ),
            update: (_, auth, controller) {
              controller ??= ControllerPointRecordDetail(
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
        child: _PagePointRecordDetailView(account, linkedEvent),
      ),
    );
  }
}

class _PagePointRecordDetailView extends StatefulWidget {
  final ModelPointRecordAccount account;
  final ModelLinkedEntryDraft? linkedEvent;
  const _PagePointRecordDetailView(this.account, this.linkedEvent);

  @override
  State<_PagePointRecordDetailView> createState() =>
      _PagePointRecordDetailViewState();
}

class _PagePointRecordDetailViewState
    extends State<_PagePointRecordDetailView> {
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
      if (mounted) _applyExplorer();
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
    final controller = context.read<ControllerPointRecordDetail>();
    final loc = AppLocalizations.of(context)!;
    unawaited(
      controller.explore(
        _filters.query(
          categories: RecordCategories.points,
          label: (key) => RecordCategories.label(loc, key),
        ),
      ),
    );
  }

  void _changeExplorerKeyword(String text) =>
      _filters.debounce(text, _applyExplorer);

  Future<bool?> showVoiceConfirmDialog(
    BuildContext context,
    List<PointRecordPreview> previews,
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
                      final updated = await _showEditDetailDialog(context, p);
                      if (updated != null) {
                        setState(() => previews[index] = updated);
                      }
                    },
                    title: Row(
                      children: [
                        Expanded(child: Text(p.description)),
                        Gaps.w8,
                        Text(
                          p.value > 0 ? '+${p.value}' : p.value.toString(),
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
    final controller = context.watch<ControllerPointRecordDetail>();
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
                resource: 'point_record_detail',
              ),
              summary: _buildSummary(account, controller),
              periodSummary: WidgetsLedgerPeriodSummary(
                points: true,
                totals: controller.explorerTotals,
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
      points: true,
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
        final controller = context.read<ControllerPointRecordDetail>();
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
    ModelPointRecordAccount account,
    ControllerPointRecordDetail controller,
  ) => WidgetsRecordTotals(
    accountId: account.id,
    accountName: account.accountName,
    kind: RecordStatisticsKind.points,
    total: controller.total ?? account.points,
    revision: controller.recordsRevision,
  );

  Widget _buildTodayList(
    ControllerPointRecordDetail controller,
    List<ModelPointRecordDetail> visibleRecords,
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
          points: true,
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
              PointRecordPreview(
                id: record.id,
                description: record.description,
                value: record.value,
                date: record.localTime,
                primaryCategory: record.primaryCategory,
                secondaryCategory: record.secondaryCategory,
              ),
              onSave: (updated) async {
                if (!isCurrent()) throw StateError('Record scope changed');
                await controller.updatePointRecordDetail(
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
    ControllerPointRecordDetail controller,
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
      remove: () => controller.deletePointRecordDetail(record.id),
      errorMessage: (error) => subscriptionErrorMessage(loc, error),
    );
  }

  Widget _buildMicButton(
    BuildContext context,
    ControllerPointRecordDetail controller,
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
                      tooltip: loc.pointsSpeechExample,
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
                          hintText: loc.pointsSpeechHint,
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
                      final List<PointRecordPreview> previews;
                      try {
                        previews = controller.parseFromSpeech(
                          _speechTextController.text,
                        );
                      } on FormatException {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(loc.pointRecordTextInvalid)),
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
    ControllerPointRecordDetail controller,
  ) async {
    final isCurrent = controller.captureWriteScope();
    if (!isCurrent()) return;
    final date = _entryOpening.begin(_newRecordDate.value);
    if (date == null) return;
    setState(() {});
    try {
      ModelPointRecordDetail? latest;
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
      final draft = ModelRecordEntryDefaults.pointDraft(
        description: widget.linkedEvent?.name ?? '',
        value: latest?.value,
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

  Future<PointRecordPreview?> _showEditDetailDialog(
    BuildContext context,
    PointRecordPreview record, {
    bool isNew = false,
    Future<EditorSaveResult> Function(PointRecordPreview)? onSave,
  }) async {
    final scope = inheritRouteViewScope(
      context,
      capturePersonalDataRouteScope(context.read<ControllerAuth>()),
    );
    EditorSaveResult? feedback;
    final saved = await showPointRecordDialog(
      context,
      record,
      isNew: isNew,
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
