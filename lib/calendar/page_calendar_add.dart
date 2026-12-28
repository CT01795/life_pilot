import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/event/widgets_event_editor_pop_guard.dart';
import 'package:life_pilot/event/widgets_event_date_alert.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/calendar/controller_calendar.dart';
import 'package:life_pilot/calendar/controller_page_calendar_add.dart';
import 'package:life_pilot/calendar/widgets_calendar_conflict_dialog.dart';
import 'package:life_pilot/event/event_save_exception.dart';
import 'package:life_pilot/event/widgets_event_country_dropdown.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/widgets_speech_input_field.dart';
import 'package:life_pilot/event/model_event_item.dart';
import 'package:life_pilot/utils/extension.dart';
import 'package:life_pilot/utils/widgets/widgets_confirmation_dialog.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:provider/provider.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';

class PageCalendarAdd extends StatefulWidget {
  final ControllerCalendar? controllerCalendar;
  final String? offlineAccount;
  final Future<List<EventItem>> Function(DateTime)? loadOfflineEventsOfDay;
  final Future<EditorSaveResult> Function(EventItem, {required bool isNew})?
  saveOffline;
  final EventItem? existingEvent;
  final EventItem? templateEvent;
  final DateTime? initialDate;

  const PageCalendarAdd({
    super.key,
    required this.controllerCalendar,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
  }) : offlineAccount = null,
       loadOfflineEventsOfDay = null,
       saveOffline = null;

  const PageCalendarAdd.offline({
    super.key,
    required String this.offlineAccount,
    required Future<List<EventItem>> Function(DateTime)
    this.loadOfflineEventsOfDay,
    required Future<EditorSaveResult> Function(EventItem, {required bool isNew})
    this.saveOffline,
    this.existingEvent,
    this.templateEvent,
    this.initialDate,
  }) : controllerCalendar = null;

  @override
  State<PageCalendarAdd> createState() => _PageCalendarAddState();
}

class _PageCalendarAddState extends State<PageCalendarAdd> {
  late final ControllerPageCalendarAdd controllerAdd;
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
        widget.controllerCalendar?.createAddController(
          existingEvent: widget.existingEvent,
          templateEvent: widget.templateEvent,
          initialDate: widget.initialDate,
        ) ??
        ControllerPageCalendarAdd(
          offlineAccount: widget.offlineAccount,
          tableName: TableNames.calendarEvents,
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
    controllerAdd.invalidateDraftConflictCheck();
    if (!mounted || (_hasUnsavedChanges && _saveFailure == null)) return;
    setState(() {
      _hasUnsavedChanges = true;
      _saveFailure = null;
    });
  }

  Future<void> _saveEvent(AppLocalizations loc) async {
    final routeScope = WidgetsRouteScope.maybeOf(context);
    final route = ModalRoute.of(context);
    final calendarCurrent = widget.controllerCalendar
        ?.captureCalendarMemoryScope();
    bool isCurrent() =>
        mounted &&
        routeScope?.isCurrent() != false &&
        calendarCurrent?.call() != false;
    if (_isSaving || !isCurrent()) return;
    if (controllerAdd.hasInvalidDates) {
      await showEventDateAlert(context);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (controllerAdd.name.trim().isEmpty) {
      setState(() => _saveFailure = loc.eventSaveError);
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
      return;
    }

    setState(() {
      _isSaving = true;
      _saveFailure = null;
    });
    try {
      FocusScope.of(context).unfocus();

      EventItem event = controllerAdd.toEventItem();
      final original = widget.existingEvent;
      final sharedOwner = original?.sharedCalendarEditable == true
          ? original?.account
          : null;
      final readDay =
          widget.loadOfflineEventsOfDay ??
          widget.controllerCalendar!.readEventsForConflict;
      final report = await controllerAdd.checkDraftConflicts(
        event,
        sharedOwner == null
            ? readDay
            : (day) async => (await readDay(day))
                  .where((other) => other.account == sharedOwner)
                  .toList(growable: false),
        isCurrent: () => isCurrent() && route?.isCurrent != false,
      );
      if (report == null || !isCurrent() || route?.isCurrent == false) return;
      bool maySave() =>
          isCurrent() &&
          widget.controllerCalendar?.canSaveCalendarDraft(original) != false;
      if (report.conflicts.isNotEmpty) {
        final shouldContinue = await confirmCalendarConflict(
          context,
          report: report,
          scope: (
            changes: Listenable.merge([
              routeScope?.changes,
              widget.controllerCalendar,
              widget.controllerCalendar?.auth,
            ]),
            isCurrent: isCurrent,
          ),
          maySave: maySave,
        );
        if (!shouldContinue || !maySave() || route?.isCurrent == false) return;
      }
      final saveOffline = widget.saveOffline;
      final EditorSaveResult feedback;
      if (saveOffline != null) {
        feedback = await saveOffline(
          event,
          isNew: widget.existingEvent == null,
        );
      } else {
        event = await controllerAdd.prepareForSave(event);
        if (!isCurrent()) return;
        feedback = await widget.controllerCalendar!.saveEventWithFeedback(
          oldEvent: widget.existingEvent ?? event,
          newEvent: event,
          isNew: widget.existingEvent == null,
        );
      }
      final hasReminderChange =
          event.reminderOptions.isNotEmpty ||
          widget.existingEvent?.reminderOptions.isNotEmpty == true;
      if (!isCurrent()) return;
      unawaited(
        showEditorSaveFeedback(
          context,
          hasReminderChange
              ? feedback
              : EditorSaveResult(
                  isCurrent: feedback.isCurrent,
                  issues: feedback.issues?.then(
                    (issues) => issues
                        .where(
                          (issue) => issue.kind != EditorSaveIssueKind.reminder,
                        )
                        .toList(),
                  ),
                ),
          isCurrent: calendarCurrent ?? () => true,
        ),
      );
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
        () => _saveFailure = message.isNotEmpty ? message : loc.eventSaveFailed,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _retryConflictCheck(Future<void> Function() retry) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await retry();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final fields = {
      EventFields.name: loc.activityName,
      EventFields.country: loc.country,
      EventFields.city: loc.city,
      EventFields.location: loc.location,
      EventFields.type: loc.keywords,
      EventFields.masterUrl: loc.masterUrl,
      EventFields.description: loc.description,
    };
    Map<String, String> selectFields(List<String> keys) => {
      for (final key in keys) key: fields[key]!,
    };
    final ink = DashboardNotebookTone.sage.accent(context);
    return ChangeNotifierProvider.value(
      value: controllerAdd,
      child: EventEditorPopGuard(
        hasChanges: _hasUnsavedChanges,
        allowExit: _allowPop,
        saving: _isSaving,
        child: Scaffold(
          appBar: AppBar(title: Text(loc.eventAddEdit)),
          bottomNavigationBar: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: _saveBar(loc, ink),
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
                    _notebookCard(
                      ink,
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
                            Gaps.h8,
                            _buildDateTimeRow(loc: loc, ctl: controllerAdd),
                          ],
                        ),
                      ),
                    ),
                    Gaps.h8,
                    _notebookCard(
                      DashboardNotebookTone.clay.accent(context),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: _buildTextFields(
                            loc: loc,
                            ctl: controllerAdd,
                            fields: selectFields([
                              EventFields.country,
                              EventFields.city,
                              EventFields.location,
                            ]),
                          ),
                        ),
                      ),
                    ),
                    Gaps.h8,
                    _notebookCard(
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
                          ..._buildTextFields(
                            loc: loc,
                            ctl: controllerAdd,
                            fields: selectFields([
                              EventFields.description,
                              EventFields.masterUrl,
                              EventFields.type,
                            ]),
                          ),
                          Gaps.h12,
                          Text(
                            loc.eventSub,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Selector<ControllerPageCalendarAdd, int>(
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
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _notebookCard(Color accent, Widget child) => Card(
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
    final controls =
        {
          EventFields.description: loc.description,
          EventFields.masterUrl: loc.masterUrl,
          EventFields.type: loc.keywords,
        }.map(
          (key, label) =>
              MapEntry(controllerAdd.getController(key: key), label),
        );
    return ListenableBuilder(
      listenable: Listenable.merge([controllerAdd, ...controls.keys]),
      builder: (context, _) {
        final reminders = controllerAdd.reminderOptions;
        final summary = [
          controllerAdd.repeatOptions.label(loc),
          if (reminders.isNotEmpty)
            reminders.map((option) => option.label(loc)).join(', '),
          for (final entry in controls.entries)
            if (entry.key.text.trim().isNotEmpty) entry.value,
          if (controllerAdd.subEvents.isNotEmpty)
            '${loc.eventSub}: ${controllerAdd.subEvents.length}',
        ];
        return Text(
          summary.join(' · '),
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
          ListenableBuilder(
            listenable: controllerAdd,
            builder: (_, _) {
              final retry = controllerAdd.conflictRetry;
              if (retry == null) return const SizedBox.shrink();
              return Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(loc.calendarConflictReadFailed),
                  TextButton(
                    onPressed: _isSaving
                        ? null
                        : () => _retryConflictCheck(retry),
                    child: Text(loc.retry),
                  ),
                ],
              );
            },
          ),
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

  // =====================================================
  // 🧱 組件建構部分
  // =====================================================
  List<Widget> _buildTextFields({
    required AppLocalizations loc,
    required ControllerPageCalendarAdd ctl,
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
    required ControllerPageCalendarAdd ctl,
    int? index,
  }) {
    return Consumer<ControllerPageCalendarAdd>(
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
    return _calendarPickerTile(
      label: type == CalendarMisc.startToS ? loc.startDate : loc.endDate,
      value: date == null ? '—' : DateFormat.yMd(loc.localeName).format(date),
      icon: Icons.calendar_today_outlined,
      onTap: onTap,
    );
  }

  Widget _buildTimeTile({
    required AppLocalizations loc,
    TimeOfDay? time,
    required VoidCallback onTap,
    required String type,
  }) {
    return _calendarPickerTile(
      label: type == CalendarMisc.startToS ? loc.startTime : loc.endTime,
      value: time?.format(context) ?? '—',
      icon: Icons.access_time,
      onTap: onTap,
    );
  }

  Widget _calendarPickerTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final ink = DashboardNotebookTone.sage.accent(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: ink.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(child: Icon(icon, size: 16, color: ink)),
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                Text(value, style: Theme.of(context).textTheme.titleSmall),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubEventCard({
    required AppLocalizations loc,
    required ControllerPageCalendarAdd ctl,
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
            _buildDateTimeRow(loc: loc, ctl: ctl, index: index),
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
