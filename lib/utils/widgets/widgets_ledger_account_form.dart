import 'package:flutter/material.dart';
import 'package:life_pilot/accounting/model_ledger_account_category.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';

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
    this.editCategory = false,
    this.editCurrency = false,
    this.editing = false,
  });
  final Future<void> Function(LedgerAccountDraft) onSave;
  final String initialName;
  final AccountCategory category;
  final String? currency;
  final bool isPoints, editCategory, editCurrency, editing;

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
    if (_saving || !_key.currentState!.validate()) return;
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
      if (mounted) Navigator.pop(context, true);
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
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(widget.editing ? loc.edit : loc.add),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _key,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: widget.initialName,
                    enabled: !_saving,
                    decoration: InputDecoration(
                      labelText: loc.accountName,
                      hintText: loc.accountName,
                    ),
                    validator: (value) => (value ?? '').trim().isEmpty
                        ? loc.offlineInvalidValue
                        : null,
                    onSaved: (value) => _name = value!.trim(),
                  ),
                  if (widget.editCategory)
                    DropdownButtonFormField<AccountCategory>(
                      initialValue: _category,
                      decoration: InputDecoration(labelText: loc.categoryLabel),
                      items: [
                        for (final choice in ModelLedgerAccountCategory.visible)
                          DropdownMenuItem(
                            value: choice,
                            child: Text(
                              choice == AccountCategory.personal
                                  ? loc.accountPersonal
                                  : widget.isPoints
                                  ? loc.pointGroup
                                  : loc.accountProject,
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => _category = value ?? _category,
                    ),
                  if (widget.editCurrency)
                    TextFormField(
                      initialValue: widget.currency ?? 'TWD',
                      enabled: !_saving,
                      decoration: InputDecoration(labelText: loc.currencyLabel),
                      validator: (value) =>
                          RegExp(
                            r'^[A-Z]{3}$',
                          ).hasMatch((value ?? '').trim().toUpperCase())
                          ? null
                          : loc.offlineInvalidValue,
                      onSaved: (value) =>
                          _currency = value!.trim().toUpperCase(),
                    ),
                  if (_failed)
                    Text(
                      _duplicate ? loc.accountAlreadyExists : loc.unknownError,
                    ),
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
            child: Text(widget.editing ? loc.save : loc.accountCreate),
          ),
        ],
      ),
    );
  }
}
