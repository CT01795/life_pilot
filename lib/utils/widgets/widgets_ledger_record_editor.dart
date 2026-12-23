import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/record_date_time.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

typedef LedgerRecordEditorInput = ({
  bool positive,
  String value,
  String description,
  DateTime date,
  String category,
  String secondary,
  String? currency,
});

/// Shared presentation. Callers supply their own parsing and persistence.
Future<T?> showLedgerRecordEditor<T>(
  BuildContext context, {
  required LedgerRecordEditorInput initial,
  required bool points,
  required bool isNew,
  required bool proposal,
  required List<String> Function(bool positive) categories,
  String Function(bool positive, String current)? categoryOnDirectionChange,
  required T? Function(LedgerRecordEditorInput) buildDraft,
  List<TextInputFormatter>? inputFormatters,
  Future<void> Function(T)? onSave,
  RouteViewScope? scope,
}) async {
  if (!context.mounted || scope?.isCurrent() == false) return null;
  final route = protectedDialogRoute<T>(
    context: context,
    scope: scope,
    builder: (_) => _LedgerRecordEditor<T>(
      initial: initial,
      points: points,
      isNew: isNew,
      proposal: proposal,
      categories: categories,
      categoryOnDirectionChange: categoryOnDirectionChange,
      buildDraft: buildDraft,
      inputFormatters: inputFormatters,
      onSave: onSave,
    ),
  );
  final result = await Navigator.of(context, rootNavigator: true).push(route);
  await route.completed;
  return result;
}

class _LedgerRecordEditor<T> extends StatefulWidget {
  const _LedgerRecordEditor({
    required this.initial,
    required this.points,
    required this.isNew,
    required this.proposal,
    required this.categories,
    required this.categoryOnDirectionChange,
    required this.buildDraft,
    required this.inputFormatters,
    required this.onSave,
  });

  final LedgerRecordEditorInput initial;
  final bool points, isNew, proposal;
  final List<String> Function(bool) categories;
  final String Function(bool, String)? categoryOnDirectionChange;
  final T? Function(LedgerRecordEditorInput) buildDraft;
  final List<TextInputFormatter>? inputFormatters;
  final Future<void> Function(T)? onSave;

  @override
  State<_LedgerRecordEditor<T>> createState() => _LedgerRecordEditorState<T>();
}

class _LedgerRecordEditorState<T> extends State<_LedgerRecordEditor<T>> {
  late final _value = TextEditingController(text: widget.initial.value);
  late final _description = TextEditingController(
    text: widget.initial.description,
  );
  late final _secondary = TextEditingController(text: widget.initial.secondary);
  late var _positive = widget.initial.positive;
  late var _date = widget.initial.date;
  late var _category = widget.initial.category;
  late var _currency = widget.initial.currency;
  late var _showSecondary = widget.initial.secondary.trim().isNotEmpty;
  bool _saving = false;
  String? _error, _quotaResource;

  @override
  void dispose() {
    _value.dispose();
    _description.dispose();
    _secondary.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || WidgetsRouteScope.maybeOf(context)?.isCurrent() == false) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final description = _description.text.trim();
    final draft = description.isEmpty
        ? null
        : widget.buildDraft((
            positive: _positive,
            value: _value.text,
            description: description,
            date: _date,
            category: _category,
            secondary: _secondary.text.trim(),
            currency: _currency,
          ));
    if (draft == null) {
      setState(() {
        _error = loc.recordInputInvalid;
        _quotaResource = null;
      });
      return;
    }
    if (widget.onSave case final save?) {
      FocusScope.of(context).unfocus();
      setState(() {
        _saving = true;
        _error = _quotaResource = null;
      });
      try {
        await save(draft);
      } catch (error) {
        if (mounted) {
          final message = subscriptionErrorMessage(loc, error);
          setState(() {
            _saving = false;
            _error = message.isEmpty ? loc.unknownError : message;
            _quotaResource = cloudQuotaResource(error);
          });
        }
        return;
      }
    }
    if (!mounted || WidgetsRouteScope.maybeOf(context)?.isCurrent() == false) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route?.isCurrent == true) {
      Navigator.pop(context, draft);
    } else if (route?.isActive == true) {
      route!.navigator?.removeRoute(route, draft);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showScopedDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (mounted && !_saving && picked != null) {
      setState(() => _date = replaceRecordDate(_date, picked));
    }
  }

  Future<void> _pickTime() async {
    final picked = await showScopedTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (mounted && !_saving && picked != null) {
      setState(() => _date = replaceRecordTime(_date, picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final ink =
        (widget.points
                ? DashboardNotebookTone.lilac
                : DashboardNotebookTone.honey)
            .accent(context);
    final categories = widget.categories(_positive);
    final title = widget.proposal
        ? loc.ledgerSubmitProposal
        : widget.isNew
        ? loc.manualEntry
        : loc.editRecord;
    final primaryAction = widget.proposal ? loc.ledgerSubmitProposal : loc.save;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        backgroundColor: notebookPaper(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        title: Row(
          children: [
            ExcludeSemantics(child: Icon(Icons.edit_note, color: ink)),
            const SizedBox(width: 8),
            Expanded(child: Text(title)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: IgnorePointer(
            ignoring: _saving,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final positive
                        in widget.points ? [true, false] : [false, true])
                      ChoiceChip(
                        selected: _positive == positive,
                        selectedColor: ink.withValues(alpha: .16),
                        avatar: Icon(
                          positive
                              ? Icons.add_circle_outline
                              : Icons.remove_circle_outline,
                          size: 18,
                        ),
                        label: Text(
                          widget.points
                              ? (positive
                                    ? loc.eventPointIncrease
                                    : loc.eventPointDecrease)
                              : (positive ? loc.eventIncome : loc.eventExpense),
                        ),
                        onSelected: (_) {
                          if (_positive == positive) return;
                          setState(() {
                            _positive = positive;
                            _category =
                                widget.categoryOnDirectionChange?.call(
                                  positive,
                                  _category,
                                ) ??
                                _category;
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _value,
                  readOnly: _saving,
                  decoration: InputDecoration(labelText: loc.recordValue),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: !widget.points,
                  ),
                  inputFormatters: widget.inputFormatters,
                ),
                if (_currency case final currency?)
                  DropdownButtonFormField<String>(
                    initialValue: currency,
                    decoration: InputDecoration(labelText: loc.currencyLabel),
                    isExpanded: true,
                    items: [
                      for (final code in currencyList)
                        DropdownMenuItem(value: code, child: Text(code)),
                    ],
                    onChanged: (value) =>
                        setState(() => _currency = value ?? currency),
                  ),
                TextField(
                  controller: _description,
                  readOnly: _saving,
                  decoration: InputDecoration(labelText: loc.description),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey(_positive),
                  isExpanded: true,
                  initialValue: categories.contains(_category)
                      ? _category
                      : RecordCategories.uncategorized,
                  decoration: InputDecoration(
                    labelText: loc.recordPrimaryCategory,
                  ),
                  items: [
                    for (final category in categories)
                      DropdownMenuItem(
                        value: category,
                        child: Text(
                          RecordCategories.label(loc, category),
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) _category = value;
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.calendar_today_outlined, color: ink),
                  title: Text(loc.recordDate),
                  subtitle: Text(DateFormat.yMd(loc.localeName).format(_date)),
                  onTap: _pickDate,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.access_time, color: ink),
                  title: Text(loc.recordTime),
                  subtitle: Text(
                    MaterialLocalizations.of(
                      context,
                    ).formatTimeOfDay(TimeOfDay.fromDateTime(_date)),
                  ),
                  onTap: _pickTime,
                ),
                if (_showSecondary)
                  TextField(
                    controller: _secondary,
                    readOnly: _saving,
                    decoration: InputDecoration(
                      labelText: loc.recordSecondaryCategory,
                    ),
                  )
                else
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _showSecondary = true),
                      icon: const Icon(Icons.add),
                      label: Text(loc.recordSecondaryCategory),
                    ),
                  ),
                if (_quotaResource case final resource?)
                  QuotaHelpActions(resource: resource),
              ],
            ),
          ),
        ),
        actions: [
          if (_error case final message?) WidgetsEditorSaveError(message),
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(loc.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: ink,
              foregroundColor: notebookPaper(context),
            ),
            onPressed: _saving ? null : _submit,
            child: _saving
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
                      const SizedBox(width: 8),
                      Flexible(child: Text(primaryAction)),
                    ],
                  )
                : Text(primaryAction),
          ),
        ],
      ),
    );
  }
}
