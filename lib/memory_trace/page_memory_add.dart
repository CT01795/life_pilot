import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_editor_pop_guard.dart';
import 'package:life_pilot/event/widgets_event_date_alert.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/event/widgets_event_cover_picker.dart';
import 'package:life_pilot/event/controller_event.dart';
import 'package:life_pilot/event/controller_page_event_add.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/widgets_event_country_dropdown.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/event/widgets_event_image.dart';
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
  final _coverPicker = EventCoverPicker(verifyImage: true);
  late final ControllerPageEventAdd controllerAdd;
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _advanced = ExpansibleController();
  bool _isSaving = false;
  bool _hasUnsavedChanges = false;
  bool _allowPop = false;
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
    controllerAdd.dispose();
    super.dispose();
  }

  void _markUnsavedChanges() {
    if (!mounted || (_hasUnsavedChanges && _saveFailure == null)) return;
    setState(() {
      _hasUnsavedChanges = true;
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
    if (controllerAdd.hasInvalidDates) {
      await showEventDateAlert(context);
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
      EventFields.country: loc.country,
      EventFields.city: loc.city,
      EventFields.location: loc.location,
      EventFields.type: loc.keywords,
      EventFields.masterUrl: loc.masterUrl,
    };
    Map<String, String> selectFields(List<String> keys) => {
      for (final key in keys) key: fields[key]!,
    };
    final clay = DashboardNotebookTone.clay.accent(context);
    return ChangeNotifierProvider.value(
      value: controllerAdd,
      child: EventEditorPopGuard(
        hasChanges: _hasUnsavedChanges,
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
                            _buildDateTimeRow(loc: loc, showTimes: false),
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
                      listenable: controllerAdd.auth ?? controllerAdd,
                      builder: (_, _) => controllerAdd.canPickMemoryImage
                          ? _buildOptionalImagePicker(loc)
                          : _paperCard(
                              clay,
                              ListTile(
                                leading: const Icon(Icons.lock_outline),
                                title: Text(loc.subscriptionImagePlusOnly),
                              ),
                            ),
                    ),
                    Gaps.h8,
                    _paperCard(
                      DashboardNotebookTone.lilac.accent(context),
                      ExpansionTile(
                        controller: _advanced,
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
                          _buildDateTimeRow(loc: loc, showDates: false),
                          ..._buildTextFields(
                            loc: loc,
                            ctl: controllerAdd,
                            fields: selectFields([
                              EventFields.country,
                              EventFields.city,
                              EventFields.location,
                              EventFields.type,
                              EventFields.masterUrl,
                            ]),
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
    final city = controllerAdd.getController(key: EventFields.city);
    final place = controllerAdd.getController(key: EventFields.location);
    final tags = controllerAdd.getController(key: EventFields.type);
    final link = controllerAdd.getController(key: EventFields.masterUrl);
    return ListenableBuilder(
      listenable: Listenable.merge([controllerAdd, city, place, tags, link]),
      builder: (context, _) {
        final address = [
          city.text.trim(),
          place.text.trim(),
        ].where((part) => part.isNotEmpty).join(' · ');
        return Text(
          [
            if (controllerAdd.startTime case final time?) time.format(context),
            if (controllerAdd.endTime case final time?)
              '${loc.endTime}: ${time.format(context)}',
            if (address.isNotEmpty) address,
            if (tags.text.trim().isNotEmpty)
              '${loc.keywords}: ${tags.text.trim()}',
            if (link.text.trim().isNotEmpty) loc.masterUrl,
            if (controllerAdd.subEvents.isNotEmpty)
              '${loc.eventSub}: ${controllerAdd.subEvents.length}',
          ].join(' · '),
          style: Theme.of(context).textTheme.bodySmall,
        );
      },
    );
  }

  Widget _saveBar(AppLocalizations loc, Color ink) => Material(
    elevation: 2,
    color: notebookPaper(context),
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

  Widget _buildOptionalImagePicker(AppLocalizations loc) {
    return Selector<ControllerPageEventAdd, String?>(
      selector: (_, ctl) => ctl.masterGraphUrl,
      builder: (context, value, _) {
        final ctl = context.read<ControllerPageEventAdd>();
        final imageValue = value?.trim();
        final original = widget.existingEvent ?? widget.templateEvent;
        final originalPhoto = imageValue == original?.masterGraphUrl?.trim();
        final thumbnail = originalPhoto
            ? original?.offlineImageThumbnail
            : null;
        final unprojected =
            originalPhoto && original?.hasUnprojectedImage == true;
        final hasValue = imageValue != null && imageValue.isNotEmpty;
        final hasLocalPreview =
            ctl.usesDeviceStorage &&
            (thumbnail?.trim().isNotEmpty == true || unprojected);
        final accent = DashboardNotebookTone.clay.accent(context);
        return _paperCard(
          accent,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Icon(Icons.photo_outlined, color: accent),
                    Text(loc.coverPhotoOptional),
                    if (hasValue)
                      IconButton(
                        tooltip: loc.delete,
                        onPressed: () => ctl.setMasterGraphUrl(null),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(ctl),
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: AdaptiveButtonLabel(
                        hasValue || hasLocalPreview ? loc.edit : loc.add,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasValue || hasLocalPreview)
                WidgetsEventImage(
                  value: imageValue,
                  height: 190,
                  preserveAspectRatio: true,
                  allowNetwork: !ctl.usesDeviceStorage,
                  offlineThumbnail: thumbnail,
                  hasUnprojectedImage: unprojected,
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickImage(ControllerPageEventAdd ctl) {
    final original = ctl.masterGraphUrl;
    final active = widget.controllerEvent?.captureDataScope();
    return _coverPicker.open(
      context,
      isCurrent: () =>
          !_isSaving &&
          ctl.canPickMemoryImage &&
          active?.call() != false &&
          widget.isCurrent?.call() != false &&
          original == ctl.masterGraphUrl,
      onSelected: ctl.setMasterGraphUrl,
    );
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
      if (e.key == EventFields.country) {
        return WidgetsEventCountryDropdown(
          label: e.value,
          value: ctl.getController(key: keyField).text,
          onChanged: (value) => ctl.updateField(keyField, value, false),
        );
      }
      return WidgetsSpeechInputField(
        field: keyField,
        label: e.value,
        textController: ctl.getController(key: keyField),
        speechController: ctl,
        onChanged: (v) => ctl.updateField(keyField, v, false),
      );
    }).toList();
  }

  Widget _buildDateTimeRow({
    required AppLocalizations loc,
    bool showDates = true,
    bool showTimes = true,
    int? index,
  }) {
    return Consumer<ControllerPageEventAdd>(
      builder: (_, ctl, _) {
        final dStart = index == null
            ? ctl.startDate
            : ctl.subEvents[index].startDate;
        final dEnd = index == null ? ctl.endDate : ctl.subEvents[index].endDate;
        final tStart = index == null
            ? ctl.startTime
            : ctl.subEvents[index].startTime;
        final tEnd = index == null ? ctl.endTime : ctl.subEvents[index].endTime;

        return Column(
          children: [
            if (showDates)
              Row(
                children: [
                  Expanded(
                    child: _buildDateTile(
                      loc: loc,
                      date: dStart,
                      onTap: () async {
                        final picked = await showScopedDatePicker(
                          context: context,
                          initialDate: dStart ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          ctl.setDate(picked, isStart: true, index: index);
                          if (ctl.hasInvalidDateRange(index: index)) {
                            await showEventDateAlert(context);
                          }
                        }
                      },
                      type: CalendarMisc.startToS,
                    ),
                  ),
                  const Text(' ~ '),
                  Expanded(
                    child: _buildDateTile(
                      loc: loc,
                      date: dEnd,
                      onTap: () async {
                        final picked = await showScopedDatePicker(
                          context: context,
                          initialDate: dEnd ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (picked != null) {
                          ctl.setDate(picked, isStart: false, index: index);
                          if (ctl.hasInvalidDateRange(index: index)) {
                            await showEventDateAlert(context);
                          }
                        }
                      },
                      type: CalendarMisc.endToE,
                    ),
                  ),
                ],
              ),
            if (showTimes)
              Row(
                children: [
                  Expanded(
                    child: _buildTimeTile(
                      loc: loc,
                      time: tStart,
                      onTap: () async {
                        final picked = await showScopedTimePicker(
                          context: context,
                          initialTime: tStart ?? TimeOfDay.now(),
                        );

                        if (picked != null) {
                          ctl.setTime(picked, isStart: true, index: index);
                        }
                      },
                      type: CalendarMisc.startToS,
                    ),
                  ),
                  const Text(' ~ '),
                  Expanded(
                    child: _buildTimeTile(
                      loc: loc,
                      time: tEnd,
                      onTap: () async {
                        final picked = await showScopedTimePicker(
                          context: context,
                          initialTime: tEnd ?? TimeOfDay.now(),
                        );

                        if (picked != null) {
                          ctl.setTime(picked, isStart: false, index: index);
                        }
                      },
                      type: CalendarMisc.endToE,
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  // =====================================================
  // 📅 時間與日期選擇
  // =====================================================
  Widget _buildDateTile({
    required AppLocalizations loc,
    DateTime? date,
    required VoidCallback onTap,
    required String type,
  }) {
    return ListTile(
      contentPadding: Insets.e0,
      visualDensity: VisualDensity(horizontal: -4, vertical: -2),
      title: Text(type == CalendarMisc.startToS ? loc.startDate : loc.endDate),
      subtitle: Text(
        date == null ? '—' : DateFormat.yMd(loc.localeName).format(date),
      ),
      trailing: const Icon(Icons.calendar_today_outlined, size: 18),
      onTap: onTap,
    );
  }

  Widget _buildTimeTile({
    required AppLocalizations loc,
    TimeOfDay? time,
    required VoidCallback onTap,
    required String type,
  }) {
    return ListTile(
      contentPadding: Insets.e0,
      visualDensity: VisualDensity(horizontal: -4, vertical: -2),
      title: Text(type == CalendarMisc.startToS ? loc.startTime : loc.endTime),
      subtitle: Text(time?.format(context) ?? '—'),
      trailing: const Icon(Icons.access_time, size: 18),
      onTap: onTap,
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
            _buildDateTimeRow(loc: loc, index: index),
            ..._buildTextFields(
              loc: loc,
              ctl: ctl,
              index: d.id,
              fields: fields,
            ),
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
