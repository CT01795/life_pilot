import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_pop_guard.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/widgets_event_place_link_editor.dart';
import 'package:life_pilot/event/widgets_event_schedule_cards.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_notebook_action_bar.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/memory_trace/controller_memory_photo_picker.dart';
import 'package:life_pilot/memory_trace/widgets_memory_photo_draft.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';

class PageMemoryAdd extends StatefulWidget {
  final ControllerEvent? controllerEvent;
  final String? offlineOwner;
  final Future<void> Function(EventItem item, {required bool isNew})?
  saveOffline;
  final EventItem? existingEvent;
  final EventItem? templateEvent;
  final DateTime? initialDate;
  final bool Function()? isCurrent;
  final bool showSavedFeedback;

  const PageMemoryAdd({
    super.key,
    required this.controllerEvent,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
    this.isCurrent,
    this.showSavedFeedback = true,
  }) : offlineOwner = null,
       saveOffline = null;

  const PageMemoryAdd.offline({
    super.key,
    required String this.offlineOwner,
    required Future<void> Function(EventItem item, {required bool isNew})
    this.saveOffline,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
    this.isCurrent,
    this.showSavedFeedback = true,
  }) : controllerEvent = null;

  @override
  State<PageMemoryAdd> createState() => _PageMemoryAddState();
}

class _PageMemoryAddState extends State<PageMemoryAdd> {
  final _photoPicker = ControllerMemoryPhotoPicker();
  late final ControllerPageEventAdd controllerAdd;
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _advanced = ExpansibleController();
  final _mainSchedule = GlobalKey();
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  bool _allowPop = false;
  bool _revealingInvalidSubEvent = false;
  String? _saveFailure;

  @override
  void initState() {
    super.initState();
    controllerAdd =
        widget.controllerEvent?.createAddController(
          existingEvent: widget.existingEvent,
          templateEvent: widget.templateEvent,
          initialDate: widget.initialDate,
        ) ??
        ControllerPageEventAdd(
          auth: null,
          offlineOwner: widget.offlineOwner,
          tableName: TableNames.memoryTrace,
          existingEvent: widget.existingEvent,
          templateEvent: widget.templateEvent,
          initialDate: widget.initialDate,
        );
    controllerAdd.onContentChanged = _markUnsavedChanges;
  }

  @override
  void dispose() {
    controllerAdd.onContentChanged = null;
    _scrollController.dispose();
    _advanced.dispose();
    _photoPicker.dispose();
    controllerAdd.dispose();
    super.dispose();
  }

  void _markUnsavedChanges() {
    if (!mounted) return;
    final hasChanges = controllerAdd.hasDraftChanges;
    if (_hasUnsavedChanges == hasChanges && _saveFailure == null) return;
    setState(() {
      _hasUnsavedChanges = hasChanges;
      _saveFailure = null;
    });
  }

  Future<void> _saveEvent(AppLocalizations loc) async {
    final scope = WidgetsRouteScope.maybeOf(context);
    bool isCurrent() =>
        mounted &&
        scope?.isCurrent() != false &&
        widget.isCurrent?.call() != false;
    if (_isSaving || !isCurrent()) return;
    if (controllerAdd.missingOriginalMemoryPhoto) {
      setState(() => _saveFailure = loc.memoryPhotoMissingOriginal);
      return;
    }
    if (controllerAdd.hasInvalidDates) {
      final sub = controllerAdd.hasInvalidDateRange()
          ? null
          : controllerAdd.firstInvalidDateSubEvent;
      void reveal() => revealEventSchedule(
        context: context,
        anchor: sub == null ? _mainSchedule : GlobalObjectKey(sub),
        scrollController: _scrollController,
        atStart: sub == null,
      );
      if (sub != null && !_advanced.isExpanded) {
        setState(() => _revealingInvalidSubEvent = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isCurrent()) return;
          _advanced.expand();
          reveal();
        });
      } else {
        reveal();
      }
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSaving = true;
      _saveFailure = null;
    });
    try {
      FocusScope.of(context).unfocus();

      EventItem event = controllerAdd.toEventItem();
      final saveOffline = widget.saveOffline;
      if (saveOffline != null) {
        await saveOffline(event, isNew: widget.existingEvent == null);
      } else {
        event = await controllerAdd.prepareMemoryForSave(event);
        if (!isCurrent()) return;
        await widget.controllerEvent!.saveEvent(
          oldEvent: widget.existingEvent ?? event,
          newEvent: event,
          isNew: widget.existingEvent == null,
        );
      }

      if (!isCurrent()) return;
      if (widget.showSavedFeedback) {
        await showEditorSaveFeedback(
          context,
          const EditorSaveResult(),
          isCurrent: isCurrent,
        );
      }
      if (context.mounted) {
        setState(() {
          _hasUnsavedChanges = false;
          _allowPop = true;
        });
        await Future<void>.delayed(Duration.zero);
        if (isCurrent() && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context, event);
        }
      }
    } on EventSaveException catch (error) {
      if (!isCurrent()) return;
      final message = switch (error.error) {
        EventSaveError.missingName => loc.eventSaveError,
        EventSaveError.duplicate => loc.eventAlreadyExists,
        EventSaveError.permissionDenied ||
        EventSaveError.standardReviewRequiresCleanDraft ||
        EventSaveError.postingSuspended => loc.eventSaveFailed,
      };
      setState(() => _saveFailure = message);
    } catch (error) {
      if (!isCurrent()) return;
      final message = subscriptionErrorMessage(loc, error);
      if (await showCloudQuotaGuidance(
        context,
        message: message,
        resource: cloudQuotaResource(error),
      )) {
        return;
      }
      if (!isCurrent()) return;
      setState(
        () => _saveFailure = message.isEmpty ? loc.eventSaveFailed : message,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final fields = {
      EventFields.name: loc.activityName,
      EventFields.description: loc.description,
      EventFields.type: loc.keywords,
    };
    Map<String, String> selectFields(List<String> keys) => {
      for (final key in keys) key: fields[key]!,
    };
    final clay = DashboardNotebookTone.clay.accent(context);
    return ChangeNotifierProvider.value(
      value: controllerAdd,
      child: WidgetsEditorPopGuard(
        hasChanges: _hasUnsavedChanges,
        notebook: true,
        captureScope: _captureEditorScope,
        allowExit: _allowPop,
        saving: _isSaving,
        child: Scaffold(
          appBar: AppBar(title: Text(loc.memoryTrace)),
          bottomNavigationBar: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: _saveBar(loc, clay),
          ),
          body: SafeArea(
            bottom: false,
            child: IgnorePointer(
              ignoring: _isSaving,
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  children: [
                    _paperCard(
                      clay,
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ..._buildTextFields(
                              loc: loc,
                              ctl: controllerAdd,
                              fields: selectFields([EventFields.name]),
                            ),
                            _buildScheduleCards(),
                            Gaps.h8,
                            ..._buildTextFields(
                              loc: loc,
                              ctl: controllerAdd,
                              fields: selectFields([EventFields.description]),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Gaps.h8,
                    ListenableBuilder(
                      listenable: Listenable.merge([
                        controllerAdd,
                        controllerAdd.auth,
                        _photoPicker,
                      ]),
                      builder: (_, _) => controllerAdd.canPickMemoryImage
                          ? MemoryPhotoDraftCard(
                              photo: controllerAdd.memoryPhotoDraft,
                              busy: _photoPicker.opening,
                              onPick: _pickImage,
                              onRemove: () =>
                                  controllerAdd.setMasterGraphUrl(null),
                            )
                          : _paperCard(
                              clay,
                              ListTile(
                                leading: const Icon(Icons.lock_outline),
                                title: Text(loc.subscriptionImagePlusOnly),
                              ),
                            ),
                    ),
                    Gaps.h8,
                    EventPlaceLinkEditor(draft: controllerAdd.placeLinkDraft()),
                    Gaps.h8,
                    _paperCard(
                      DashboardNotebookTone.lilac.accent(context),
                      ExpansionTile(
                        controller: _advanced,
                        expansionAnimationStyle: _revealingInvalidSubEvent
                            ? AnimationStyle.noAnimation
                            : null,
                        onExpansionChanged: (expanded) {
                          if (!expanded && _revealingInvalidSubEvent) {
                            setState(() => _revealingInvalidSubEvent = false);
                          }
                        },
                        shape: const Border(),
                        collapsedShape: const Border(),
                        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          12,
                          0,
                          12,
                          12,
                        ),
                        title: Text(loc.calendarEditorAdvanced),
                        subtitle: _advancedSummary(loc),
                        children: [
                          ..._buildTextFields(
                            loc: loc,
                            ctl: controllerAdd,
                            fields: selectFields([EventFields.type]),
                          ),
                          Gaps.h12,
                          Text(
                            loc.eventSub,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Selector<ControllerPageEventAdd, int>(
                            selector: (_, ctl) => ctl.subEvents.length,
                            builder: (_, length, _) => Column(
                              children: [
                                for (var index = 0; index < length; index++)
                                  _buildSubEventCard(
                                    loc: loc,
                                    ctl: controllerAdd,
                                    index: index,
                                    fields: fields,
                                  ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: _addSubEvent,
                            icon: const Icon(Icons.add),
                            label: Text(loc.eventAddSub),
                          ),
                        ],
                      ),
                    ),
                    if (!controllerAdd.usesDeviceStorage &&
                        widget.existingEvent == null)
                      const SubscriptionUsageBanner(resource: 'memory_trace'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _paperCard(Color accent, Widget child) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: notebookPaper(context),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: accent.withValues(alpha: .25)),
    ),
    child: child,
  );

  Widget _advancedSummary(AppLocalizations loc) {
    final tags = controllerAdd.getController(key: EventFields.type);
    return ListenableBuilder(
      listenable: Listenable.merge([controllerAdd, tags]),
      builder: (context, _) {
        return Text(
          [
            if (tags.text.trim().isNotEmpty)
              '${loc.keywords}: ${tags.text.trim()}',
            if (controllerAdd.subEvents.isNotEmpty)
              '${loc.eventSub}: ${controllerAdd.subEvents.length}',
          ].join(' · '),
          style: Theme.of(context).textTheme.bodySmall,
        );
      },
    );
  }

  Widget _saveBar(AppLocalizations loc, Color ink) => NotebookActionBar(
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveFailure case final message?) WidgetsEditorSaveError(message),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: _isSaving || _allowPop ? null : () => _saveEvent(loc),
              style: FilledButton.styleFrom(
                backgroundColor: ink,
                foregroundColor: notebookPaper(context),
              ),
              child: _isSaving
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: loc.loading,
                          ),
                        ),
                        Gaps.w8,
                        Flexible(child: Text(loc.save)),
                      ],
                    )
                  : Text(loc.save),
            ),
          ),
        ],
      ),
    ),
  );

  void _addSubEvent() {
    controllerAdd.addSubEvent();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final bottom = _scrollController.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(bottom);
      } else {
        _scrollController.animateTo(
          bottom,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _pickImage() async {
    final route = ModalRoute.of(context);
    final original = controllerAdd.memoryPhotoDraft;
    await runWithSourceRouteScope(context, _captureEditorScope(), (
      active,
    ) async {
      await _photoPicker.choose(
        isCurrent: () =>
            active.isCurrent() &&
            !_isSaving &&
            controllerAdd.canPickMemoryImage &&
            controllerAdd.memoryPhotoDraft == original,
        sourceVisible: () => mounted && route?.isCurrent != false,
        confirm: (preview) => confirmMemoryPhotoDraft(
          context: context,
          scope: active,
          preview: preview,
        ),
        onConfirmed: controllerAdd.setMasterGraphUrl,
        onGalleryFailure: () {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
          );
        },
      );
    });
  }

  // =====================================================
  // 🧱 組件建構部分
  // =====================================================
  List<Widget> _buildTextFields({
    required AppLocalizations loc,
    required ControllerPageEventAdd ctl,
    required Map<String, String> fields,
    String? index,
  }) {
    final Map<String, String> currentFields = Map.from(fields);
    return currentFields.entries.map((e) {
      final keyField = index == null ? e.key : '${e.key}_sub_$index';
      return WidgetsSpeechInputField(
        field: keyField,
        label: e.value,
        textController: ctl.getController(key: keyField),
        speechController: ctl,
        onChanged: (v) => ctl.updateField(keyField, v, false),
      );
    }).toList();
  }

  RouteViewScope _captureEditorScope() {
    final parent = WidgetsRouteScope.maybeOf(context);
    final controller = widget.controllerEvent;
    final current = controller?.captureDataScope();
    return (
      changes: Listenable.merge([
        parent?.changes,
        controller,
        controller?.auth,
      ]),
      isCurrent: () =>
          mounted &&
          parent?.isCurrent() != false &&
          current?.call() != false &&
          widget.isCurrent?.call() != false,
    );
  }

  Widget _buildScheduleCards({String? subEventId}) {
    return Consumer<ControllerPageEventAdd>(
      builder: (_, ctl, _) {
        int? subIndex() => subEventId == null
            ? null
            : ctl.subEvents.indexWhere((event) => event.id == subEventId);
        final index = subIndex();
        if (index == -1) return const SizedBox.shrink();
        final sub = index == null ? null : ctl.subEvents[index];
        return EventScheduleCards(
          key: sub == null ? _mainSchedule : GlobalObjectKey(sub),
          startDate: sub == null ? ctl.startDate : sub.startDate,
          endDate: sub == null ? ctl.endDate : sub.endDate,
          startTime: sub == null ? ctl.startTime : sub.startTime,
          endTime: sub == null ? ctl.endTime : sub.endTime,
          invalidDateRange: ctl.hasInvalidDateRange(index: index),
          captureScope: _captureEditorScope,
          onDateChanged: (date, {required isStart}) {
            final current = subIndex();
            if (current != -1) {
              ctl.setDate(date, isStart: isStart, index: current);
            }
          },
          onTimeChanged: (time, {required isStart}) {
            final current = subIndex();
            return current == -1
                ? null
                : ctl.setTime(time, isStart: isStart, index: current);
          },
        );
      },
    );
  }

  Widget _buildSubEventCard({
    required AppLocalizations loc,
    required ControllerPageEventAdd ctl,
    required Map<String, String> fields,
    required int index,
  }) {
    final d = ctl.subEvents[index];

    return Card(
      key: ValueKey(d.id),
      color: DashboardNotebookTone.lilac.accent(context).withValues(alpha: .08),
      child: Padding(
        padding: Insets.all4,
        child: Column(
          children: [
            _buildScheduleCards(subEventId: d.id),
            ..._buildTextFields(
              loc: loc,
              ctl: ctl,
              index: d.id,
              fields: fields,
            ),
            Gaps.h8,
            EventPlaceLinkEditor(draft: ctl.placeLinkDraft(subEventId: d.id)),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${index + 1} ${d.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  tooltip: loc.delete,
                  onPressed: () async {
                    final event = ctl
                        .subEvents[index]; // 假設你有 subEvents list 裡的 item 為 event

                    final shouldDelete = await showConfirmationDialog(
                      context: context,
                      content: loc.deleteNumberedItem(index + 1, event.name),
                      confirmText: loc.delete,
                      cancelText: loc.cancel,
                    );

                    if (shouldDelete == true) {
                      controllerAdd.removeSubEvent(index);
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
