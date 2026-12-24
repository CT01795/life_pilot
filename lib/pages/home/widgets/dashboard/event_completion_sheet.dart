import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/model/event/model_event_completion_choice.dart';
import 'package:life_pilot/pages/home/widgets/dashboard/dashboard_notebook_card.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/decimal_input_formatter.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/value_parser.dart';
import 'package:life_pilot/utils/widgets/widgets_adaptive_button.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<EventCompletionChoice?> showEventCompletionSheet(
  BuildContext context, {
  required String eventName,
  String? accountingAccountName,
  required String accountingCurrency,
  String? pointAccountName,
  bool allowPoints = true,
  bool allowMemory = true,
  bool initialAccountingIsIncome = false,
  String initialAccountingCategory = RecordCategories.uncategorized,
  bool initialPointsArePositive = true,
  String initialPointCategory = RecordCategories.uncategorized,
  RouteViewScope? scope,
}) => showModalBottomSheet<EventCompletionChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  constraints: const BoxConstraints(maxWidth: 640),
  builder: (context) {
    final sheet = _EventCompletionSheet(
      eventName: eventName,
      accountingAccountName: accountingAccountName,
      accountingCurrency: accountingCurrency,
      pointAccountName: pointAccountName,
      allowPoints: allowPoints,
      allowMemory: allowMemory,
      initialAccountingIsIncome: initialAccountingIsIncome,
      initialAccountingCategory: initialAccountingCategory,
      initialPointsArePositive: initialPointsArePositive,
      initialPointCategory: initialPointCategory,
    );
    return scope == null
        ? sheet
        : WidgetsRouteScope(
            changes: scope.changes,
            isCurrent: scope.isCurrent,
            child: sheet,
          );
  },
);

class _EventCompletionSheet extends StatefulWidget {
  const _EventCompletionSheet({
    required this.eventName,
    required this.accountingAccountName,
    required this.accountingCurrency,
    required this.pointAccountName,
    required this.allowPoints,
    required this.allowMemory,
    required this.initialAccountingIsIncome,
    required this.initialAccountingCategory,
    required this.initialPointsArePositive,
    required this.initialPointCategory,
  });

  final String eventName;
  final String? accountingAccountName;
  final String accountingCurrency;
  final String? pointAccountName;
  final bool allowPoints;
  final bool allowMemory;
  final bool initialAccountingIsIncome;
  final String initialAccountingCategory;
  final bool initialPointsArePositive;
  final String initialPointCategory;

  @override
  State<_EventCompletionSheet> createState() => _EventCompletionSheetState();
}

class _EventCompletionSheetState extends State<_EventCompletionSheet> {
  final _accountingController = TextEditingController();
  final _pointController = TextEditingController();
  bool _addToMemory = false;
  bool _addAccounting = false;
  late bool _accountingIsIncome;
  bool _addPoints = false;
  late bool _pointsArePositive;
  late String _accountingCategory;
  late String _pointCategory;
  DateTime _recordDate = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _recordTime = TimeOfDay.now();
  bool get _hasExtras => _addToMemory || _addAccounting || _addPoints;

  void _completeOnly() => setState(() {
    _addToMemory = _addAccounting = _addPoints = false;
  });

  @override
  void initState() {
    super.initState();
    _accountingIsIncome = widget.initialAccountingIsIncome;
    final accountingCategories = _accountingIsIncome
        ? RecordCategories.accountingIncome
        : RecordCategories.accountingExpense;
    _accountingCategory =
        accountingCategories.contains(widget.initialAccountingCategory)
        ? widget.initialAccountingCategory
        : RecordCategories.uncategorized;
    _pointsArePositive = widget.initialPointsArePositive;
    _pointCategory =
        RecordCategories.points.contains(widget.initialPointCategory) &&
            widget.initialPointCategory != RecordCategories.reserved
        ? widget.initialPointCategory
        : RecordCategories.uncategorized;
  }

  @override
  void dispose() {
    _accountingController.dispose();
    _pointController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: LayoutBuilder(
        builder: (context, box) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: box.maxHeight * (keyboard > 0 ? 1 : .92),
          ),
          child: Material(
            color: notebookPaper(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(
                    child: SingleChildScrollView(
                      key: const ValueKey('event-completion-form'),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.outlineVariant,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                          Gaps.h12,
                          Text(
                            loc.completeEventTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          Gaps.h4,
                          Text(
                            widget.eventName,
                            style: theme.textTheme.titleMedium,
                          ),
                          Gaps.h12,
                          DashboardNotebookCard(
                            tone: DashboardNotebookTone.sage,
                            prominent: !_hasExtras,
                            child: ListTile(
                              leading: Icon(
                                _hasExtras
                                    ? Icons.radio_button_unchecked
                                    : Icons.check_circle_outline,
                                color: DashboardNotebookTone.sage.accent(
                                  context,
                                ),
                              ),
                              title: Text(loc.eventCompletionOnly),
                              subtitle: Text(loc.completeEventMessage),
                              selected: !_hasExtras,
                              onTap: _hasExtras ? _completeOnly : null,
                            ),
                          ),
                          Gaps.h12,
                          Text(
                            loc.eventCompletionOptional,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: DashboardNotebookTone.clay.accent(context),
                            ),
                          ),
                          Gaps.h4,
                          ..._options(context),
                        ],
                      ),
                    ),
                  ),
                  _footer(
                    context,
                    summaryHeight: (box.maxHeight * .26)
                        .clamp(0, 132)
                        .toDouble(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _options(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return [
      if (widget.allowMemory)
        _CompletionOption(
          tone: DashboardNotebookTone.lilac,
          icon: Icons.auto_stories_outlined,
          title: loc.memoryAdd,
          hint: loc.addRecordToMemoryHint,
          value: _addToMemory,
          onChanged: (value) => setState(() => _addToMemory = value ?? false),
        ),
      _CompletionOption(
        tone: DashboardNotebookTone.clay,
        icon: Icons.payments_outlined,
        title: loc.accountRecords,
        subtitle: widget.accountingAccountName ?? loc.eventCompletionNoAccount,
        hint: loc.expandToAddRecordHint,
        value: _addAccounting,
        onChanged: widget.accountingAccountName == null
            ? null
            : (value) => setState(() => _addAccounting = value ?? false),
      ),
      if (_addAccounting) ...[
        Gaps.h8,
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.remove_circle_outline),
              label: Text(loc.eventExpense),
            ),
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(loc.eventIncome),
            ),
          ],
          selected: {_accountingIsIncome},
          onSelectionChanged: (value) {
            if (value.isEmpty) return;
            setState(() {
              _accountingIsIncome = value.first;
              _accountingCategory = RecordCategories.uncategorized;
            });
          },
        ),
        Gaps.h12,
        TextField(
          controller: _accountingController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [DecimalInputFormatter()],
          decoration: InputDecoration(
            labelText: loc.recordValue,
            suffixText: widget.accountingCurrency,
            prefixIcon: Icon(
              _accountingIsIncome
                  ? Icons.add_circle_outline
                  : Icons.remove_circle_outline,
            ),
          ),
        ),
        Gaps.h12,
        DropdownButtonFormField<String>(
          key: ValueKey(_accountingIsIncome),
          initialValue: _accountingCategory,
          isExpanded: true,
          decoration: InputDecoration(labelText: loc.recordPrimaryCategory),
          items:
              (_accountingIsIncome
                      ? RecordCategories.accountingIncome
                      : RecordCategories.accountingExpense)
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(RecordCategories.label(loc, category)),
                    ),
                  )
                  .toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _accountingCategory = value);
            }
          },
        ),
      ],
      if (widget.allowPoints)
        _CompletionOption(
          tone: DashboardNotebookTone.honey,
          icon: Icons.stars_outlined,
          title: loc.pointsRecord,
          subtitle: widget.pointAccountName ?? loc.eventCompletionNoAccount,
          hint: loc.expandToAddRecordHint,
          value: _addPoints,
          onChanged: widget.pointAccountName == null
              ? null
              : (value) => setState(() => _addPoints = value ?? false),
        ),
      if (widget.allowPoints && _addPoints) ...[
        Gaps.h8,
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: true,
              icon: const Icon(Icons.add_circle_outline),
              label: Text(loc.eventPointIncrease),
            ),
            ButtonSegment(
              value: false,
              icon: const Icon(Icons.remove_circle_outline),
              label: Text(loc.eventPointDecrease),
            ),
          ],
          selected: {_pointsArePositive},
          onSelectionChanged: (value) {
            if (value.isEmpty) return;
            setState(() => _pointsArePositive = value.first);
          },
        ),
        Gaps.h12,
        TextField(
          controller: _pointController,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: loc.recordValue,
            suffixText: loc.pointsUnit,
            prefixIcon: Icon(
              _pointsArePositive
                  ? Icons.add_circle_outline
                  : Icons.remove_circle_outline,
            ),
          ),
        ),
        Gaps.h12,
        DropdownButtonFormField<String>(
          initialValue: _pointCategory,
          isExpanded: true,
          decoration: InputDecoration(labelText: loc.recordPrimaryCategory),
          items: RecordCategories.points
              .where((category) => category != RecordCategories.reserved)
              .map(
                (category) => DropdownMenuItem(
                  value: category,
                  child: Text(RecordCategories.label(loc, category)),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) setState(() => _pointCategory = value);
          },
        ),
      ],
      if (_addToMemory || _addAccounting || _addPoints) ...[
        Gaps.h12,
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              _CompletionDateTimeRow(
                icon: Icons.calendar_today_outlined,
                label: loc.recordDate,
                value: DateFormat.yMMMd(loc.localeName).format(_recordDate),
                onPressed: () async {
                  final value = await showScopedDatePicker(
                    context: context,
                    initialDate: _recordDate,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2200),
                  );
                  if (value != null && mounted) {
                    setState(() => _recordDate = value);
                  }
                },
              ),
              if (_addAccounting || _addPoints)
                _CompletionDateTimeRow(
                  icon: Icons.schedule_outlined,
                  label: loc.recordTime,
                  value: _recordTime.format(context),
                  onPressed: () async {
                    final value = await showScopedTimePicker(
                      context: context,
                      initialTime: _recordTime,
                    );
                    if (value != null && mounted) {
                      setState(() => _recordTime = value);
                    }
                  },
                ),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _footer(BuildContext context, {required double summaryHeight}) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Material(
      key: const ValueKey('event-completion-footer'),
      color: DashboardNotebookTone.honey.accent(context).withValues(alpha: .08),
      child: ListenableBuilder(
        listenable: Listenable.merge([_accountingController, _pointController]),
        builder: (context, _) {
          final accounting = _parseAmount(_accountingController);
          final points = tryParseIntValue(_pointController.text);
          final number = NumberFormat('#,##0.####', loc.localeName);
          String amount(num? value, String unit, {required bool positive}) =>
              value == null || value <= 0
              ? loc.eventCompletionEnterAmount
              : '${positive ? '+' : '−'}${number.format(value)} $unit'.trim();
          final rows = [
            if (_addToMemory) loc.memoryAdd,
            if (_addAccounting)
              '${_accountingIsIncome ? loc.eventIncome : loc.eventExpense} · '
                  '${widget.accountingAccountName} · '
                  '${amount(accounting, widget.accountingCurrency, positive: _accountingIsIncome)}',
            if (widget.allowPoints && _addPoints)
              '${loc.pointsRecord} · ${widget.pointAccountName} · '
                  '${amount(points, loc.pointsUnit, positive: _pointsArePositive)}',
          ];
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 1),
              if (rows.isNotEmpty && summaryHeight > 0)
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: summaryHeight),
                  child: SingleChildScrollView(
                    key: const ValueKey('event-completion-summary'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.eventCompletionReview,
                          style: theme.textTheme.titleSmall,
                        ),
                        for (final row in rows) Text(row),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: AdaptiveButtonBar(
                  alignment: MainAxisAlignment.end,
                  overflowAlignment: OverflowBarAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: AdaptiveButtonLabel(loc.cancel),
                    ),
                    FilledButton.icon(
                      onPressed:
                          _canSubmit(
                            accountingValue: accounting,
                            pointValue: points,
                          )
                          ? () => Navigator.pop(
                              context,
                              _choice(accounting, points),
                            )
                          : null,
                      icon: const Icon(Icons.check_circle_outline),
                      label: AdaptiveButtonLabel(loc.confirm),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  EventCompletionChoice _choice(num? accounting, int? points) =>
      EventCompletionChoice(
        addToMemory: _addToMemory,
        incomeValue: _addAccounting && _accountingIsIncome ? accounting : null,
        incomeCategory: _accountingCategory,
        expenseValue: _addAccounting && !_accountingIsIncome
            ? accounting
            : null,
        expenseCategory: _accountingCategory,
        pointValue: widget.allowPoints && _addPoints
            ? (_pointsArePositive ? points : -points!)
            : null,
        pointCategory: _pointCategory,
        recordedAt: DateTime(
          _recordDate.year,
          _recordDate.month,
          _recordDate.day,
          _recordTime.hour,
          _recordTime.minute,
        ),
      );

  num? _parseAmount(TextEditingController controller) =>
      tryParseNumValue(controller.text.replaceAll(',', ''));

  bool _canSubmit({required num? accountingValue, required int? pointValue}) {
    return (!_addAccounting ||
            (accountingValue != null && accountingValue > 0)) &&
        (!_addPoints || (pointValue != null && pointValue > 0));
  }
}

class _CompletionOption extends StatelessWidget {
  const _CompletionOption({
    required this.tone,
    required this.icon,
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final DashboardNotebookTone tone;
  final IconData icon;
  final String title, hint;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: DashboardNotebookCard(
      tone: tone,
      child: Tooltip(
        message: hint,
        child: CheckboxListTile(
          value: value,
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle!),
          secondary: Icon(
            icon,
            color: onChanged == null ? null : tone.accent(context),
          ),
          controlAffinity: ListTileControlAffinity.trailing,
          onChanged: onChanged,
        ),
      ),
    ),
  );
}

class _CompletionDateTimeRow extends StatelessWidget {
  const _CompletionDateTimeRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon),
            Gaps.w16,
            Expanded(child: Text(label)),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(onPressed: onPressed, child: Text(value)),
        ),
      ],
    ),
  );
}
