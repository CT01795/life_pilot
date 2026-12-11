import 'package:flutter/material.dart';

import 'model_family_handbook.dart';

class WidgetsFamilyDateDialog extends StatefulWidget {
  const WidgetsFamilyDateDialog({super.key, required this.initialDate});

  final DateTime initialDate;

  @override
  State<WidgetsFamilyDateDialog> createState() =>
      _WidgetsFamilyDateDialogState();
}

class _WidgetsFamilyDateDialogState extends State<WidgetsFamilyDateDialog> {
  final _form = GlobalKey<FormState>();
  late final _date = TextEditingController(
    text: familyDateKey(widget.initialDate),
  );

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  void _apply() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, parseFamilyDateInput(_date.text));
    }
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Form(
              key: _form,
              child: TextFormField(
                controller: _date,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                decoration: const InputDecoration(
                  labelText: '手動輸入日期',
                  hintText: familyDateInputHint,
                ),
                validator: (text) => parseFamilyDateInput(text ?? '') == null
                    ? familyDateInputError
                    : null,
                onFieldSubmitted: (_) => _apply(),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(onPressed: _apply, child: const Text('套用日期')),
            ),
            CalendarDatePicker(
              initialDate: widget.initialDate,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200, 12, 31),
              onDateChanged: (date) => Navigator.pop(context, date),
            ),
          ],
        ),
      ),
    ),
  );
}
