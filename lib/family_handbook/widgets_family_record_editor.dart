import 'package:flutter/material.dart';

import 'model_family_handbook.dart';
import 'model_family_templates.dart';

class WidgetsFamilyRecordEditor extends StatefulWidget {
  const WidgetsFamilyRecordEditor({
    super.key,
    required this.template,
    this.existing,
    this.initialDate,
    required this.enabled,
    required this.pickDate,
    required this.onSave,
    required this.onChange,
  });
  final FamilyTemplate template;
  final FamilyRecord? existing;
  final DateTime? initialDate;
  final bool enabled;
  final Future<DateTime?> Function(DateTime) pickDate;
  final void Function(
    DateTime date,
    int? minute,
    bool uncertain,
    Map<String, String> values,
  )
  onSave;
  final VoidCallback onChange;

  @override
  State<WidgetsFamilyRecordEditor> createState() =>
      _WidgetsFamilyRecordEditorState();
}

class _WidgetsFamilyRecordEditorState extends State<WidgetsFamilyRecordEditor> {
  final _form = GlobalKey<FormState>();
  late final _date = TextEditingController(
    text: familyDateKey(
      widget.existing?.recordDate ?? widget.initialDate ?? DateTime.now(),
    ),
  );
  late final _time = TextEditingController(
    text: familyTimeLabel(widget.existing?.recordMinute),
  );
  late final _values = {...?widget.existing?.values};
  late final _rows = <Object>[
    for (final group in widget.template.groups) ...[group, ...group.fields],
  ];
  late bool _uncertain = widget.existing?.dateUncertain ?? false;
  final _dates = <String, TextEditingController>{};
  String? _fieldError;

  void _changed() {
    if (_fieldError != null) setState(() => _fieldError = null);
    widget.onChange();
  }

  @override
  void dispose() {
    _date.dispose();
    _time.dispose();
    for (final controller in _dates.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseTime(String value) {
    final match = RegExp(
      r'^([01][0-9]|2[0-3]):([0-5][0-9])$',
    ).firstMatch(value.trim());
    return match == null
        ? null
        : int.parse(match.group(1)!) * 60 + int.parse(match.group(2)!);
  }

  Widget _dateInput(
    TextEditingController controller,
    String label, {
    bool required = false,
    ValueChanged<String>? onChanged,
  }) => TextFormField(
    controller: controller,
    decoration: InputDecoration(
      labelText: label,
      hintText: familyDateInputHint,
      suffixIcon: IconButton(
        tooltip: '選擇日期',
        onPressed: !widget.enabled
            ? null
            : () async {
                final date = await widget.pickDate(
                  parseFamilyDateInput(controller.text) ?? DateTime.now(),
                );
                if (mounted && date != null) {
                  controller.text = familyDateKey(date);
                  onChanged?.call(controller.text);
                  _changed();
                }
              },
        icon: const Icon(Icons.calendar_month_outlined),
      ),
    ),
    enabled: widget.enabled,
    keyboardType: TextInputType.text,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    onChanged: (text) {
      onChanged?.call(text);
      _changed();
    },
    autovalidateMode: AutovalidateMode.onUserInteraction,
    validator: (text) => !required && (text?.trim().isEmpty ?? true)
        ? null
        : parseFamilyDateInput(text ?? '') == null
        ? familyDateInputError
        : null,
  );

  Widget _field(FamilyField field) => switch (field.kind) {
    FamilyFieldKind.check => CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(field.label),
      value: _values[field.id] == 'true',
      onChanged: !widget.enabled
          ? null
          : (value) {
              setState(() {
                if (value == true) {
                  _values[field.id] = 'true';
                } else {
                  _values.remove(field.id);
                }
              });
              _changed();
            },
    ),
    FamilyFieldKind.date => _dateInput(
      _dates.putIfAbsent(
        field.id,
        () => TextEditingController(text: _values[field.id]),
      ),
      field.label,
      onChanged: (text) => _values[field.id] = text,
    ),
    _ => TextFormField(
      initialValue: _values[field.id],
      enabled: widget.enabled,
      maxLength: field.kind == FamilyFieldKind.notes ? 8000 : 250,
      minLines: field.kind == FamilyFieldKind.notes ? 2 : 1,
      maxLines: field.kind == FamilyFieldKind.notes ? 6 : 1,
      keyboardType: field.kind == FamilyFieldKind.notes
          ? TextInputType.multiline
          : TextInputType.text,
      autocorrect: false,
      enableIMEPersonalizedLearning: false,
      decoration: InputDecoration(labelText: field.label),
      onChanged: (value) {
        _values[field.id] = value;
        _changed();
      },
    ),
  };

  void _save() {
    final date = parseFamilyDateInput(_date.text);
    final minute = _parseTime(_time.text);
    final formValid = _form.currentState!.validate();
    if (date == null) {
      _showFieldError('事件／紀錄日期（必填）：$familyDateInputError');
      return;
    }
    if (_time.text.trim().isNotEmpty && minute == null) {
      _showFieldError('事件時間：請用 24 小時格式（HH:MM）');
      return;
    }
    final values = Map<String, String>.of(_values);
    // Lazy rows may not be mounted when the user saves. Validate the entire
    // draft, including date fields that have already scrolled off screen.
    for (final field in _rows.whereType<FamilyField>()) {
      if (field.kind != FamilyFieldKind.date) continue;
      final text = values[field.id]?.trim() ?? '';
      if (text.isEmpty) {
        values.remove(field.id);
        continue;
      }
      final parsed = parseFamilyDateInput(text);
      if (parsed == null) {
        _showFieldError('${field.label}：$familyDateInputError');
        return;
      }
      values[field.id] = familyDateKey(parsed);
    }
    if (formValid) widget.onSave(date, minute, _uncertain, values);
  }

  void _showFieldError(String message) => setState(() => _fieldError = message);

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _rows.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return _header(context);
              return switch (_rows[index - 1]) {
                final FamilyFieldGroup group => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    Text(
                      group.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
                final FamilyField field => KeyedSubtree(
                  key: ValueKey(field.id),
                  child: _field(field),
                ),
                _ => const SizedBox.shrink(),
              };
            },
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_fieldError case final error?)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: widget.enabled ? _save : null,
                icon: const Icon(Icons.save_outlined),
                label: const Text('儲存紀錄'),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _header(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        widget.template.title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      Text(
        familySections
            .firstWhere((section) => section.number == widget.template.section)
            .guidance,
      ),
      _dateInput(_date, '事件／紀錄日期（必填）', required: true),
      TextFormField(
        controller: _time,
        enabled: widget.enabled,
        keyboardType: TextInputType.datetime,
        decoration: const InputDecoration(
          labelText: '事件時間（可留白）',
          hintText: 'HH:MM',
        ),
        onChanged: (_) => _changed(),
        validator: (text) =>
            (text?.trim().isEmpty ?? true) || _parseTime(text!) != null
            ? null
            : '請用 24 小時格式輸入時間（HH:MM）',
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('實際日期不確定（仍請填最接近的日期）'),
        value: _uncertain,
        onChanged: !widget.enabled
            ? null
            : (value) {
                setState(() => _uncertain = value ?? false);
                _changed();
              },
      ),
    ],
  );
}
