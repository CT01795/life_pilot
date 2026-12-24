import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

typedef LedgerAccountDraft = ({
  String name,
  AccountCategory category,
  String? currency,
});

class WidgetsLedgerAccountForm extends StatefulWidget {
  const WidgetsLedgerAccountForm({
    super.key,
    required this.onSave,
    this.initialName = '',
    this.category = AccountCategory.personal,
    this.currency,
    this.isPoints = false,
    this.editCurrency = false,
    this.editing = false,
  });
  final Future<void> Function(LedgerAccountDraft) onSave;
  final String initialName;
  final AccountCategory category;
  final String? currency;
  final bool isPoints, editCurrency, editing;

  @override
  State<WidgetsLedgerAccountForm> createState() =>
      _WidgetsLedgerAccountFormState();
}

class _WidgetsLedgerAccountFormState extends State<WidgetsLedgerAccountForm> {
  final _key = GlobalKey<FormState>();
  late String _name = widget.initialName;
  late String? _currency = widget.currency;
  late AccountCategory _category =
      ModelLedgerAccountCategory.visible.contains(widget.category)
      ? widget.category
      : AccountCategory.personal;
  bool _saving = false;
  bool _failed = false;
  bool _duplicate = false;

  Future<void> _save() async {
    final scope = WidgetsRouteScope.maybeOf(context);
    final route = ModalRoute.of(context);
    if (_saving ||
        scope?.isCurrent() == false ||
        !_key.currentState!.validate()) {
      return;
    }
    _key.currentState!.save();
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.onSave((
        name: _name,
        category: _category,
        currency: _currency,
      ));
      if (mounted && scope?.isCurrent() != false && route?.isCurrent == true) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _failed = true;
        _duplicate = error is DuplicateLedgerAccountName;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final scope = WidgetsRouteScope.maybeOf(context);
    final ink =
        (widget.isPoints
                ? DashboardNotebookTone.honey
                : DashboardNotebookTone.clay)
            .accent(context);
    String categoryLabel(AccountCategory choice) =>
        choice == AccountCategory.personal
        ? loc.accountPersonal
        : widget.isPoints
        ? loc.pointGroup
        : loc.accountProject;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        backgroundColor: notebookPaper(context),
        icon: Icon(
          widget.isPoints
              ? Icons.stars_outlined
              : Icons.account_balance_wallet_outlined,
          color: ink,
        ),
        title: Text(widget.editing ? loc.edit : loc.add),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: widget.initialName,
                    enabled: !_saving,
                    decoration: InputDecoration(
                      labelText: loc.accountName,
                      hintText: loc.accountName,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? loc.offlineInvalidValue
                        : null,
                    onSaved: (value) => _name = value!.trim(),
                  ),
                  const SizedBox(height: 12),
                  MenuAnchor(
                    builder: (_, menu, _) => ListTile(
                      tileColor: ink.withValues(alpha: .09),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(Icons.label_outline, color: ink),
                      title: Text(loc.categoryLabel),
                      subtitle: Text(categoryLabel(_category)),
                      trailing: const Icon(Icons.expand_more),
                      enabled: !_saving,
                      onTap: _saving
                          ? null
                          : () {
                              if (scope?.isCurrent() == false) return;
                              if (menu.isOpen) {
                                menu.close();
                              } else {
                                menu.open();
                              }
                            },
                    ),
                    menuChildren: [
                      for (final choice in ModelLedgerAccountCategory.visible)
                        MenuItemButton(
                          leadingIcon: Icon(
                            choice == _category
                                ? Icons.check
                                : Icons.label_outline,
                          ),
                          onPressed: _saving
                              ? null
                              : () {
                                  if (scope?.isCurrent() != false) {
                                    setState(() => _category = choice);
                                  }
                                },
                          child: Text(categoryLabel(choice)),
                        ),
                    ],
                  ),
                  if (!widget.isPoints && widget.editCurrency) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: widget.currency,
                      enabled: !_saving,
                      decoration: InputDecoration(
                        labelText: loc.currencyLabel,
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) =>
                          RegExp(
                            r'^[A-Z]{3}$',
                          ).hasMatch((value ?? '').trim().toUpperCase())
                          ? null
                          : loc.offlineInvalidValue,
                      onSaved: (value) =>
                          _currency = value!.trim().toUpperCase(),
                    ),
                  ] else if (!widget.isPoints && widget.currency != null) ...[
                    const SizedBox(height: 12),
                    Text('${loc.currencyLabel} · ${widget.currency}'),
                    Text(
                      loc.ledgerAccountCurrencyHistory,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (_failed) ...[
                    const SizedBox(height: 12),
                    Text(
                      _duplicate ? loc.accountAlreadyExists : loc.unknownError,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_saving) ...[
                  const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(widget.editing ? loc.save : loc.accountCreate),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
