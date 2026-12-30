import 'package:flutter/material.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/widgets_quota_guidance.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/utils/controller_ledger_category_draft.dart';
import 'package:life_pilot/utils/controller_ledger_currency_draft.dart';
import 'package:life_pilot/utils/controller_ledger_record_draft.dart';
import 'package:life_pilot/utils/controller_ledger_schedule_draft.dart';
import 'package:life_pilot/utils/model_ledger_amount.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_amount_field.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_schedule_field.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_pop_guard.dart';

export 'package:life_pilot/utils/controller_ledger_record_draft.dart'
    show LedgerRecordEditorInput;

typedef LedgerQuickEntryTarget = ({String account, bool temporary});

/// Shared presentation. Callers supply their own parsing and persistence.
Future<T?> showLedgerRecordEditor<T>(
  BuildContext context, {
  required LedgerRecordEditorInput initial,
  required bool points,
  required bool isNew,
  required bool proposal,
  LedgerQuickEntryTarget? quickEntry,
  String? accountCurrency,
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
      quickEntry: quickEntry,
      accountCurrency: accountCurrency,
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
    required this.quickEntry,
    required this.accountCurrency,
    required this.categories,
    required this.categoryOnDirectionChange,
    required this.buildDraft,
    required this.inputFormatters,
    required this.onSave,
  });

  final LedgerRecordEditorInput initial;
  final bool points, isNew, proposal;
  final LedgerQuickEntryTarget? quickEntry;
  final String? accountCurrency;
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
  final _editorScroll = ScrollController();
  late final _classification = ControllerLedgerCategoryDraft(
    positive: widget.initial.positive,
    category: widget.initial.category,
    categories: widget.categories,
    onDirectionChange: widget.categoryOnDirectionChange,
  );
  late final _schedule = ControllerLedgerScheduleDraft(widget.initial.date);
  late final _draftState = ControllerLedgerRecordDraft(widget.initial);
  late final _draftTextChanges = Listenable.merge([
    _value,
    _description,
    _secondary,
  ]);
  late final _currency = ControllerLedgerCurrencyDraft(
    widget.initial.currency,
    accountCurrency: widget.accountCurrency,
  );
  late var _showSecondary = widget.initial.secondary.trim().isNotEmpty;
  bool _saving = false, _submitted = false;
  String? _error, _quotaResource;

  @override
  void dispose() {
    _value.dispose();
    _description.dispose();
    _secondary.dispose();
    _editorScroll.dispose();
    super.dispose();
  }

  LedgerRecordEditorInput _readDraft() => (
    positive: _classification.positive,
    value: _value.text,
    description: _description.text.trim(),
    date: _schedule.value,
    category: _classification.category,
    secondary: _secondary.text.trim(),
    currency: _currency.currency,
  );

  LedgerAmountIssue? _amountIssue(String value) => ModelLedgerAmount.check(
    value,
    isPoints: widget.points,
    positive: _classification.positive,
    proposal: widget.proposal,
  );

  String? _amountError(AppLocalizations loc, String value) {
    if (!_submitted && value.trim().isEmpty) return null;
    return switch (_amountIssue(value)) {
      LedgerAmountIssue.amount => loc.ledgerAmountInvalid,
      LedgerAmountIssue.points => loc.ledgerPointsInvalid,
      LedgerAmountIssue.proposalLimit => loc.ledgerPointsProposalLimit,
      null => null,
    };
  }

  Future<void> _submit() async {
    if (_saving || WidgetsRouteScope.maybeOf(context)?.isCurrent() == false) {
      return;
    }
    final loc = AppLocalizations.of(context)!;
    final input = _readDraft();
    final issue = _amountIssue(input.value);
    final draft = input.description.isEmpty || issue != null
        ? null
        : widget.buildDraft(input);
    if (draft == null) {
      setState(() {
        _submitted = true;
        _error = input.description.isEmpty || issue == null
            ? loc.recordInputInvalid
            : null;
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
    if (!_canEditSchedule) return;
    final picked = await showScopedDatePicker(
      context: context,
      initialDate: _schedule.value,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (_canEditSchedule && picked != null) {
      setState(() => _schedule.selectDate(picked));
    }
  }

  Future<void> _pickTime() async {
    if (!_canEditSchedule) return;
    final picked = await showScopedTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_schedule.value),
    );
    if (_canEditSchedule && picked != null) {
      setState(() => _schedule.selectTime(picked));
    }
  }

  bool get _canEditSchedule =>
      mounted &&
      !_saving &&
      WidgetsRouteScope.maybeOf(context)?.isCurrent() != false &&
      ModalRoute.of(context)?.isCurrent != false;

  void _returnToToday() {
    if (_canEditSchedule) setState(() => _schedule.selectDate(DateTime.now()));
  }

  String _directionLabel(AppLocalizations loc, bool positive) => widget.points
      ? (positive ? loc.eventPointIncrease : loc.eventPointDecrease)
      : (positive ? loc.eventIncome : loc.eventExpense);

  Future<void> _pickCurrency() async {
    final parent = WidgetsRouteScope.maybeOf(context);
    final selected = _currency.currency;
    if (_saving || selected == null || parent?.isCurrent() == false) return;
    Future<void> open(RouteViewScope? scope) async {
      final choice = await showProtectedDialog<String>(
        context: context,
        scope: scope,
        builder: (_) => _LedgerCurrencyPicker(selected: selected),
      );
      if (!mounted ||
          _saving ||
          scope?.isCurrent() == false ||
          choice == null) {
        return;
      }
      if (_currency.select(choice)) setState(() {});
    }

    if (parent == null) {
      await open(null);
    } else {
      await runWithSourceRouteScope(context, parent, open);
    }
  }

  Future<void> _pickCategory() async {
    final parent = WidgetsRouteScope.maybeOf(context);
    if (_saving || parent?.isCurrent() == false) return;
    final direction = _classification.positive;
    final options = List<String>.of(_classification.options);
    final selected = _classification.displayedCategory;
    final loc = AppLocalizations.of(context)!;
    Future<void> open(RouteViewScope? scope) async {
      final choice = await showProtectedDialog<String>(
        context: context,
        scope: scope,
        builder: (_) => _LedgerCategoryPicker(
          directionLabel: _directionLabel(loc, direction),
          options: options,
          selected: selected,
        ),
      );
      if (!mounted ||
          _saving ||
          scope?.isCurrent() == false ||
          choice == null) {
        return;
      }
      setState(
        () => _classification.selectCategory(choice, forDirection: direction),
      );
    }

    if (parent == null) {
      await open(null);
    } else {
      await runWithSourceRouteScope(context, parent, open);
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
    final title = widget.proposal
        ? loc.ledgerSubmitProposal
        : widget.isNew
        ? loc.manualEntry
        : loc.editRecord;
    final primaryAction = widget.proposal ? loc.ledgerSubmitProposal : loc.save;
    final buttons = [
      TextButton(
        onPressed: _saving ? null : () => Navigator.maybePop(context),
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
    ];
    return ListenableBuilder(
      listenable: _draftTextChanges,
      builder: (context, child) => WidgetsEditorPopGuard(
        hasChanges: _draftState.hasChanges(_readDraft()),
        allowExit: false,
        saving: _saving,
        notebook: true,
        proposal: widget.proposal,
        unfocusBeforeConfirm: true,
        editorScrollController: _editorScroll,
        child: child!,
      ),
      child: PrimaryScrollController(
        controller: _editorScroll,
        automaticallyInheritForPlatforms: TargetPlatform.values.toSet(),
        child: AlertDialog(
          scrollable: true,
          backgroundColor: notebookPaper(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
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
                  ValueListenableBuilder(
                    valueListenable: _value,
                    builder: (context, value, _) => WidgetsLedgerAmountField(
                      controller: _value,
                      points: widget.points,
                      positive: _classification.positive,
                      saving: _saving,
                      currency: _currency.currency,
                      errorText: _amountError(loc, value.text),
                      inputFormatters: widget.inputFormatters,
                      onDirection: (positive) {
                        if (_classification.positive == positive) return;
                        setState(
                          () => _classification.selectDirection(positive),
                        );
                      },
                    ),
                  ),
                  if (!widget.points && _currency.currency != null)
                    _LedgerCurrencySummary(
                      currency: _currency.currency!,
                      accountCurrency: _currency.accountCurrency,
                      onTap: _saving ? null : _pickCurrency,
                    ),
                  TextField(
                    controller: _description,
                    readOnly: _saving,
                    decoration: InputDecoration(labelText: loc.description),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.label_outline, color: ink),
                    trailing: const Icon(Icons.chevron_right),
                    title: Text(loc.recordPrimaryCategory),
                    subtitle: Text(
                      RecordCategories.label(
                        loc,
                        _classification.displayedCategory,
                      ),
                    ),
                    onTap: _saving ? null : _pickCategory,
                  ),
                  const SizedBox(height: 8),
                  WidgetsLedgerScheduleField(
                    value: _schedule.value,
                    onDate: _saving ? null : _pickDate,
                    onTime: _saving ? null : _pickTime,
                    onToday: _saving ? null : _returnToToday,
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
            if (widget.quickEntry case final target?)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_error case final message?)
                    WidgetsEditorSaveError(message),
                  ValueListenableBuilder(
                    valueListenable: _value,
                    builder: (context, value, _) {
                      final positive = _classification.positive;
                      final tone = positive
                          ? DashboardNotebookTone.sage
                          : DashboardNotebookTone.clay;
                      final unit = widget.points
                          ? loc.pointsUnit
                          : _currency.currency;
                      final amount = _amountIssue(value.text) == null
                          ? value.text.trim()
                          : '—';
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tone.paperTint(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          key: const ValueKey('ledger-quick-entry-summary'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              target.account,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              [
                                _directionLabel(loc, positive),
                                [amount, ?unit].join(' '),
                              ].join(' · '),
                              style: TextStyle(color: tone.accent(context)),
                            ),
                            if (target.temporary || widget.proposal)
                              Text(
                                [
                                  if (target.temporary)
                                    loc.dashboardAccountOneEntry,
                                  if (widget.proposal) loc.ledgerSharedAccount,
                                ].join(' · '),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    spacing: 8,
                    children: buttons,
                  ),
                ],
              )
            else ...[
              if (_error case final message?) WidgetsEditorSaveError(message),
              ...buttons,
            ],
          ],
        ),
      ),
    );
  }
}

class _LedgerCategoryPicker extends StatelessWidget {
  const _LedgerCategoryPicker({
    required this.directionLabel,
    required this.options,
    required this.selected,
  });

  final String directionLabel;
  final List<String> options;
  final String selected;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    return AlertDialog(
      scrollable: true,
      backgroundColor: notebookPaper(context),
      title: Text(loc.recordPrimaryCategory),
      content: SizedBox(
        width: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              directionLabel,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(color: chrome.mutedInk),
            ),
            const SizedBox(height: 8),
            for (final category in options)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                selected: category == selected,
                selectedColor: chrome.selectedInk,
                selectedTileColor: chrome.selected,
                title: Text(RecordCategories.label(loc, category)),
                trailing: category == selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () {
                  if (WidgetsRouteScope.maybeOf(context)?.isCurrent() ==
                      false) {
                    return;
                  }
                  Navigator.pop(context, category);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
      ],
    );
  }
}

class _LedgerCurrencySummary extends StatelessWidget {
  const _LedgerCurrencySummary({
    required this.currency,
    required this.accountCurrency,
    required this.onTap,
  });

  final String currency;
  final String? accountCurrency;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final style = Theme.of(context).textTheme;
    final main = accountCurrency?.trim();
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.ledgerEntryCurrency,
                            style: style.labelMedium,
                          ),
                          Text(
                            currency,
                            style: style.titleMedium?.copyWith(
                              color: chrome.selectedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, size: 18),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 1, height: 36, child: ColoredBox(color: chrome.line)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loc.ledgerAccountMainCurrency, style: style.labelMedium),
                  Text(
                    main == null || main.isEmpty
                        ? loc.ledgerMainCurrencyUnavailable
                        : main,
                    style: style.titleMedium?.copyWith(color: chrome.mutedInk),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LedgerCurrencyPicker extends StatefulWidget {
  const _LedgerCurrencyPicker({required this.selected});

  final String selected;

  @override
  State<_LedgerCurrencyPicker> createState() => _LedgerCurrencyPickerState();
}

class _LedgerCurrencyPickerState extends State<_LedgerCurrencyPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final chrome = NotebookChrome.of(context);
    final options = ControllerLedgerCurrencyDraft.matchingCodes(_query);
    return AlertDialog(
      scrollable: true,
      backgroundColor: notebookPaper(context),
      title: Text(loc.ledgerEntryCurrency),
      content: SizedBox(
        width: 340,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: InputDecoration(
                labelText: loc.ledgerCurrencyCodeSearch,
                prefixIcon: const Icon(Icons.search),
              ),
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (text) => setState(() => _query = text),
            ),
            const SizedBox(height: 8),
            if (options.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(loc.ledgerCurrencyNoMatches),
              ),
            for (final code in options)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                selected: code == widget.selected,
                selectedColor: chrome.selectedInk,
                selectedTileColor: chrome.selected,
                title: Text(code),
                trailing: code == widget.selected
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () {
                  if (WidgetsRouteScope.maybeOf(context)?.isCurrent() ==
                      false) {
                    return;
                  }
                  Navigator.pop(context, code);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
      ],
    );
  }
}
