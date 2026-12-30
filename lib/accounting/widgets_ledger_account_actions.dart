import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/record_statistics/model_ledger_record_tile.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/record_categories.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_record_deletion_confirmation.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/model_editor_save_result.dart';
import 'package:life_pilot/utils/widgets/widgets_editor_save_feedback.dart';

Future<bool> showLedgerAccountCreator(
  BuildContext context, {
  required bool points,
  required AccountCategory category,
  String? currency,
  required RouteViewScope scope,
  required Future<EditorSaveResult?> Function(LedgerAccountDraft) onSave,
}) async {
  EditorSaveResult? feedback;
  final saved = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (_) => WidgetsLedgerAccountForm(
      isPoints: points,
      category: category,
      editCurrency: !points,
      currency: currency,
      onSave: (draft) async {
        if (!context.mounted || !scope.isCurrent()) {
          throw StateError('Account scope changed');
        }
        feedback = await onSave(draft);
      },
    ),
  );
  if (saved != true || !context.mounted || !scope.isCurrent()) return false;
  if (feedback case final result?) {
    await showEditorSaveFeedback(
      context,
      result,
      isCurrent: () => context.mounted && scope.isCurrent(),
    );
  } else {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.ledgerAccountCreated),
      ),
    );
  }
  return true;
}

Future<void> showLedgerAccountIdentityEditor(
  BuildContext context, {
  required String name,
  required String category,
  String? currency,
  required bool points,
  required Future<EditorSaveResult> Function(LedgerAccountDraft) onSave,
  required RouteViewScope scope,
}) async {
  EditorSaveResult? feedback;
  final saved = await showProtectedDialog<bool>(
    context: context,
    scope: scope,
    builder: (_) => WidgetsLedgerAccountForm(
      initialName: name,
      category: ModelLedgerAccountCategory.normalize(category),
      isPoints: points,
      currency: currency,
      editing: true,
      onSave: (draft) async {
        if (!context.mounted || !scope.isCurrent()) {
          throw StateError('Account scope changed');
        }
        feedback = await onSave(draft);
      },
    ),
  );
  if (saved == true &&
      context.mounted &&
      scope.isCurrent() &&
      feedback != null) {
    await showEditorSaveFeedback(
      context,
      feedback!,
      isCurrent: () => context.mounted && scope.isCurrent(),
    );
  }
}

/// The removal callback reports only the write outcome. Any refresh failure
/// belongs to the list's retry state and must not invite a second deletion.
Future<bool> runLedgerRecordDeletion(
  BuildContext context, {
  required RouteViewScope scope,
  required LedgerRecordTileData record,
  required String accountName,
  required Future<bool> Function() remove,
  String Function(Object)? errorMessage,
}) async {
  bool active() => context.mounted && scope.isCurrent();
  if (!active()) return false;
  final loc = AppLocalizations.of(context)!;
  final value = record.value;
  final unit = record.points ? loc.pointsUnit : record.currency?.trim();
  final formatter = NumberFormat(
    record.points ? '#,##0' : '#,##0.####',
    loc.localeName,
  );
  final amount = value == null
      ? '—'
      : [
          '${value > 0 ? '+' : ''}${formatter.format(value)}',
          if (unit != null && unit.isNotEmpty) unit,
        ].join(' ');
  if (!await confirmRecordDeletion(
        context,
        scope: scope,
        title: record.description.trim().isEmpty
            ? RecordCategories.label(loc, record.primaryCategory)
            : record.description,
        date: record.date,
        account: accountName,
        amount: amount,
        hint: loc.subscriptionDeleteRecordHint,
      ) ||
      !active()) {
    return false;
  }
  try {
    if (!await remove() || !active()) return false;
  } catch (error) {
    if (active()) {
      final message = errorMessage?.call(error) ?? '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message.isEmpty ? loc.deleteError : message)),
      );
    }
    return false;
  }
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(loc.ledgerRecordDeleted)));
  return true;
}

Future<String?> _chooseLedgerAccountCurrency(
  BuildContext context, {
  required RouteViewScope scope,
  required String accountName,
  required String? currentCurrency,
}) => showProtectedDialog<String>(
  context: context,
  scope: scope,
  builder: (_) => _LedgerMainCurrencyPicker(
    accountName: accountName,
    currentCurrency: currentCurrency,
  ),
);

class _LedgerMainCurrencyPicker extends StatefulWidget {
  const _LedgerMainCurrencyPicker({
    required this.accountName,
    required this.currentCurrency,
  });

  final String accountName;
  final String? currentCurrency;

  @override
  State<_LedgerMainCurrencyPicker> createState() =>
      _LedgerMainCurrencyPickerState();
}

class _LedgerMainCurrencyPickerState extends State<_LedgerMainCurrencyPicker> {
  late final _current = widget.currentCurrency?.trim().toUpperCase();
  late String? _selected = _current;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final sage = DashboardNotebookTone.sage;
    final options = currencyList.where((code) => code.contains(_query));
    final canConfirm =
        _selected != _current && currencyList.contains(_selected);
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      icon: Icon(Icons.currency_exchange, color: sage.accent(context)),
      title: Text(loc.accountSwitchCurrency),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.accountName, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _currencyNote(
                    loc.ledgerAccountMainCurrency,
                    _current == null || _current.isEmpty
                        ? loc.ledgerMainCurrencyUnavailable
                        : _current,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _currencyNote(
                    loc.ledgerNewMainCurrency,
                    canConfirm ? _selected! : '—',
                    selected: canConfirm,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(loc.ledgerAccountCurrencyHistory),
            const SizedBox(height: 12),
            TextField(
              decoration: InputDecoration(
                labelText: loc.ledgerCurrencyCodeSearch,
                prefixIcon: const Icon(Icons.search),
              ),
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (text) =>
                  setState(() => _query = text.trim().toUpperCase()),
            ),
            if (options.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(loc.ledgerCurrencyNoMatches),
              ),
            for (final code in options)
              ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                title: Text(code),
                selected: code == _selected,
                selectedColor: sage.accent(context),
                selectedTileColor: sage.paperTint(context),
                trailing: code == _selected
                    ? const Icon(Icons.check_circle_outline)
                    : null,
                onTap: () => setState(() => _selected = code),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: sage.accent(context),
            foregroundColor: notebookPaper(context),
          ),
          onPressed: canConfirm
              ? () => Navigator.pop(context, _selected)
              : null,
          child: Text(loc.confirm),
        ),
      ],
    );
  }

  Widget _currencyNote(String label, String code, {bool selected = false}) {
    final chrome = NotebookChrome.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chrome.line),
        color: selected ? DashboardNotebookTone.sage.paperTint(context) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          Text(code, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

/// Keeps the picker and write scoped to the account displayed by this card.
class LedgerCurrencyActionButton extends StatefulWidget {
  const LedgerCurrencyActionButton({
    super.key,
    required this.accountName,
    required this.currentCurrency,
    required this.save,
    required this.refresh,
    required this.scope,
  });

  final Future<bool> Function(String) save;
  final String accountName;
  final String? currentCurrency;
  final Future<void> Function() refresh;
  final RouteViewScope scope;

  @override
  State<LedgerCurrencyActionButton> createState() =>
      _LedgerCurrencyActionButtonState();
}

class _LedgerCurrencyActionButtonState
    extends State<LedgerCurrencyActionButton> {
  bool _busy = false;
  bool _picking = false;
  int _attempt = 0;

  Future<void> _choose() async {
    final action = widget;
    if (_picking || _busy || !action.scope.isCurrent()) return;
    final messenger = ScaffoldMessenger.of(context);
    final loc = AppLocalizations.of(context)!;
    _picking = true;
    try {
      final currency = await _chooseLedgerAccountCurrency(
        context,
        scope: action.scope,
        accountName: action.accountName,
        currentCurrency: action.currentCurrency,
      );
      if (currency == null || !mounted || !action.scope.isCurrent()) {
        return;
      }
      final attempt = ++_attempt;
      bool current() =>
          mounted && attempt == _attempt && action.scope.isCurrent();
      setState(() => _busy = true);
      if (!await action.save(currency)) return;
      if (!current()) return;
      Future<void> refresh() async {
        if (!current()) return;
        try {
          await action.refresh();
        } catch (_) {
          if (current()) {
            messenger.showSnackBar(
              SnackBar(
                content: Text(loc.ledgerCurrencyRefreshFailed),
                action: SnackBarAction(label: loc.retry, onPressed: refresh),
              ),
            );
          }
        }
      }

      await refresh();
    } catch (_) {
      if (mounted && action.scope.isCurrent()) {
        messenger.showSnackBar(
          SnackBar(content: Text(loc.ledgerCurrencySaveFailed)),
        );
      }
    } finally {
      _picking = false;
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.accountSwitchCurrency,
    onPressed: _busy ? null : _choose,
    icon: _busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : const Icon(Icons.currency_exchange),
  );
}

Future<bool> _confirmLedgerAccountDeletion(
  BuildContext context, {
  required String name,
  required AccountCategory category,
  required bool deviceOnly,
  String? currency,
  required RouteViewScope scope,
}) async {
  return await showProtectedDialog<bool>(
        context: context,
        scope: scope,
        builder: (dialog) {
          final loc = AppLocalizations.of(dialog)!;
          final theme = Theme.of(dialog);
          final colors = theme.colorScheme;
          final warning = DashboardNotebookTone.clay;
          final safe = DashboardNotebookTone.sage;
          final unit = currency?.trim();
          final categoryLabel = switch (category) {
            AccountCategory.personal => loc.accountPersonal,
            AccountCategory.project => loc.accountProject,
            AccountCategory.master => loc.accountMaster,
          };
          return AlertDialog(
            backgroundColor: notebookPaper(dialog),
            icon: Icon(Icons.delete_outline, color: colors.error),
            title: Text(loc.ledgerDeleteEntireAccount),
            scrollable: true,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: warning.paperTint(dialog),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: NotebookChrome.of(dialog).line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(categoryLabel),
                        if (unit != null && unit.isNotEmpty)
                          Text('${loc.ledgerAccountMainCurrency} · $unit'),
                        if (deviceOnly) Text(loc.ledgerAccountDeviceOnly),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(loc.ledgerDeleteAccountImpact),
              ],
            ),
            actions: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(foregroundColor: colors.error),
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(loc.delete),
              ),
              FilledButton(
                autofocus: true,
                style: FilledButton.styleFrom(
                  backgroundColor: safe.paperTint(dialog),
                  foregroundColor: safe.accent(dialog),
                ),
                onPressed: () => Navigator.pop(dialog, false),
                child: Text(loc.ledgerKeepAccount),
              ),
            ],
          );
        },
      ) ==
      true;
}

/// Only a rejected write receives a delete error. Read failures are presented
/// by the overview's existing retry, which never repeats the deletion.
Future<bool> runLedgerAccountDeletion(
  BuildContext context, {
  required String name,
  required AccountCategory category,
  required bool deviceOnly,
  String? currency,
  required Future<void> Function() remove,
  required RouteViewScope scope,
}) async {
  bool current() => context.mounted && scope.isCurrent();
  if (!current() ||
      !await _confirmLedgerAccountDeletion(
        context,
        name: name,
        category: category,
        deviceOnly: deviceOnly,
        currency: currency,
        scope: scope,
      )) {
    return false;
  }
  if (!current()) return false;
  try {
    await remove();
    return true;
  } catch (_) {
    if (current()) {
      final loc = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
    }
    return false;
  }
}
