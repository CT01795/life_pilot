import 'package:flutter/foundation.dart' show compute, Uint8List;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/controller_offline_records.dart';
import 'package:life_pilot/local_storage/model_offline_records.dart';
import 'package:life_pilot/utils/graph.dart';
import 'package:life_pilot/utils/json_object_list_parser.dart';

class PageOfflineWorkspace extends StatefulWidget {
  const PageOfflineWorkspace({
    required this.access,
    required this.profile,
    super.key,
  });
  final ControllerOfflineAccess access;
  final OfflineProfile profile;

  @override
  State<PageOfflineWorkspace> createState() => _PageOfflineWorkspaceState();
}

class _PageOfflineWorkspaceState extends State<PageOfflineWorkspace> {
  static const _sections = [
    OfflineRecordKind.calendar,
    OfflineRecordKind.memories,
    OfflineRecordKind.accounting,
    OfflineRecordKind.points,
    OfflineRecordKind.grammar,
    OfflineRecordKind.sentence,
    OfflineRecordKind.translation,
    OfflineRecordKind.social,
  ];
  late final _controller = ControllerOfflineRecords(
    widget.access,
    widget.profile,
  );
  OfflineRecordKind _kind = OfflineRecordKind.calendar;
  Map<String, dynamic>? _parent;
  late Future<List<Map<String, dynamic>>> _rows = _read();
  int _offset = 0;

  Future<List<Map<String, dynamic>>> _read() => _controller.read(
    _kind,
    parentId: _parent?['id'] as String?,
    offset: _offset,
  );

  void _section(OfflineRecordKind kind, [Map<String, dynamic>? parent]) {
    setState(() {
      _kind = kind;
      _parent = parent;
      _offset = 0;
      _rows = _read();
    });
  }

  void _page(int position) {
    setState(() {
      _offset = position;
      _rows = _read();
    });
  }

  Future<void> _edit([Map<String, dynamic>? row]) async {
    final kind = _kind;
    final parent = _parent;
    final id = row?['id'] as String?;
    final parentId = parent?['id'] as String?;
    Widget editor(Map<String, dynamic>? detail) => _OfflineRecordEditor(
      kind: kind,
      row: detail,
      defaultCurrency: parent?['main_currency'] as String?,
      save: (fields) =>
          _controller.save(kind, fields, id: id, parentId: parentId),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => id == null
          ? editor(null)
          : _OfflineDetailDialog(
              read: () => _controller.readDetail(kind, id, parentId: parentId),
              editor: editor,
            ),
    );
    if (saved == true && mounted) _page(0);
  }

  Future<void> _delete(String id) async {
    final loc = AppLocalizations.of(context)!;
    final kind = _kind;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.confirmDelete),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(loc.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _controller.delete(kind, id);
      if (mounted) _page(0);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(loc.deleteError)));
      }
    }
  }

  String _label(AppLocalizations loc, OfflineRecordKind kind) => switch (kind) {
    OfflineRecordKind.calendar => loc.pagCalendar,
    OfflineRecordKind.memories => loc.memoryTrace,
    OfflineRecordKind.accounting ||
    OfflineRecordKind.accountingEntry => loc.accountRecords,
    OfflineRecordKind.points ||
    OfflineRecordKind.pointsEntry => loc.pointsRecord,
    OfflineRecordKind.grammar =>
      '${loc.myQuestions} · ${loc.englishRpgAdventureTitle}',
    OfflineRecordKind.sentence =>
      '${loc.myQuestions} · ${loc.wordSentenceBuilderTitle}',
    OfflineRecordKind.translation =>
      '${loc.myQuestions} · ${loc.translationTitle}',
    OfflineRecordKind.social => '${loc.myQuestions} · ${loc.socialTitle}',
  };

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.offlineUseDevice),
        actions: [
          IconButton(
            tooltip: loc.offlineLockSwitch,
            onPressed: widget.access.lock,
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: Column(
        children: [
          ListTile(
            title: Text(widget.profile.account),
            subtitle: Text(
              '${loc.offlineWorkspaceHint}\n${loc.offlineReconnectHint}',
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (_parent != null)
                  IconButton(
                    tooltip: loc.close,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => _section(_kind.parent!),
                  ),
                Expanded(
                  child: DropdownButton<OfflineRecordKind>(
                    isExpanded: true,
                    value: _kind.parent ?? _kind,
                    items: [
                      for (final kind in _sections)
                        DropdownMenuItem(
                          value: kind,
                          child: Text(
                            _label(loc, kind),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (kind) {
                      if (kind != null) _section(kind);
                    },
                  ),
                ),
                IconButton(
                  onPressed: () => _edit(),
                  icon: const Icon(Icons.add),
                  tooltip: loc.add,
                ),
              ],
            ),
          ),
          if (_parent != null) Text('${_parent!['account']}'),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _rows,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () => _page(_offset),
                      child: Text(loc.retry),
                    ),
                  );
                }
                final rows = snapshot.data ?? [];
                final visible = rows
                    .take(ControllerOfflineRecords.pageSize)
                    .toList();
                return ListView(
                  children: [
                    if (rows.isEmpty) Center(child: Text(loc.noData)),
                    for (final row in visible)
                      ListTile(
                        title: Text('${row[_kind.title] ?? ''}'),
                        subtitle: Text(
                          [
                            if (_kind.date != null && row[_kind.date!] != null)
                              _dayLabel(row[_kind.date!]),
                            if (_kind.isEntry)
                              '${row['value'] ?? ''} ${row['currency'] ?? ''}',
                            if (_kind.isEvent && row['is_completed'] == true)
                              loc.eventCompleted,
                          ].join(' · '),
                        ),
                        onTap: _kind.isLedger
                            ? () => _section(_kind.child!, row)
                            : () => _edit(row),
                        trailing: PopupMenuButton<bool>(
                          onSelected: (edit) =>
                              edit ? _edit(row) : _delete(row['id'] as String),
                          itemBuilder: (_) => [
                            PopupMenuItem(value: true, child: Text(loc.edit)),
                            PopupMenuItem(
                              value: false,
                              child: Text(loc.delete),
                            ),
                          ],
                        ),
                      ),
                    if (_offset > 0 || rows.length > visible.length)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_offset > 0)
                            IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).previousPageTooltip,
                              onPressed: () => _page(
                                _offset - ControllerOfflineRecords.pageSize,
                              ),
                              icon: const Icon(Icons.chevron_left),
                            ),
                          if (rows.length > visible.length)
                            IconButton(
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).nextPageTooltip,
                              onPressed: () => _page(
                                _offset + ControllerOfflineRecords.pageSize,
                              ),
                              icon: const Icon(Icons.chevron_right),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

String _dayLabel(Object? value) {
  final date = DateTime.tryParse('${value ?? ''}');
  return date == null ? '' : DateFormat('yyyy-MM-dd').format(date.toLocal());
}

class _OfflineDetailDialog extends StatefulWidget {
  const _OfflineDetailDialog({required this.read, required this.editor});
  final Future<Map<String, dynamic>> Function() read;
  final Widget Function(Map<String, dynamic>) editor;

  @override
  State<_OfflineDetailDialog> createState() => _OfflineDetailDialogState();
}

class _OfflineDetailDialogState extends State<_OfflineDetailDialog> {
  late var _detail = widget.read();

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _detail,
    builder: (context, snapshot) {
      final detail = snapshot.data;
      if (snapshot.connectionState == ConnectionState.done && detail != null) {
        return widget.editor(detail);
      }
      final loc = AppLocalizations.of(context)!;
      return AlertDialog(
        title: Text(loc.edit),
        content: snapshot.hasError
            ? Text(loc.dashboardLoadFailed)
            : const SizedBox.square(
                dimension: 32,
                child: Center(child: CircularProgressIndicator()),
              ),
        actions: [
          if (snapshot.hasError)
            TextButton(
              onPressed: () => setState(() => _detail = widget.read()),
              child: Text(loc.retry),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(loc.close),
          ),
        ],
      );
    },
  );
}

class _OfflineRecordEditor extends StatefulWidget {
  const _OfflineRecordEditor({
    required this.kind,
    required this.row,
    required this.defaultCurrency,
    required this.save,
  });
  final OfflineRecordKind kind;
  final Map<String, dynamic>? row;
  final String? defaultCurrency;
  final Future<void> Function(Map<String, Object?>) save;

  @override
  State<_OfflineRecordEditor> createState() => _OfflineRecordEditorState();
}

class _OfflineRecordEditorState extends State<_OfflineRecordEditor> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, Object?>{};
  bool _saving = false;
  bool _failed = false;
  bool _badDates = false;
  late bool _completed = widget.row?['is_completed'] == true;
  late final _choices =
      (widget.row?['choices'] as List?)?.whereType<Map>().toList() ?? [];
  late var _best = _choices
      .indexWhere((choice) => choice['is_best'] == true)
      .clamp(0, 2);
  late final _image = _readImage(widget.row?['master_graph_url']);
  late final _subEvents = parseJsonObjectList(widget.row?['sub_events']);
  OfflineRecordKind get _kind => widget.kind;

  Future<Uint8List?>? _readImage(Object? image) {
    if (image is! String || image.isEmpty || image.startsWith('http')) {
      return null;
    }
    final encoded = image.startsWith('data:') ? image.split(',').last : image;
    return compute(decodeBase64InIsolate, encoded);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _form.currentState!.save();
    final Map<String, Object?> data;
    try {
      data = OfflineRecordDraft.encode(
        _kind,
        _fields,
        previous: widget.row,
        completed: _completed,
        bestChoice: _best,
        now: DateTime.now(),
      );
    } on FormatException {
      setState(() => _badDates = true);
      return;
    }
    setState(() {
      _saving = true;
      _badDates = false;
      _failed = false;
    });
    try {
      await widget.save(data);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final row = widget.row;
    return AlertDialog(
      title: Text(row == null ? loc.add : loc.edit),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_image != null)
                  FutureBuilder<Uint8List?>(
                    future: _image,
                    builder: (context, snapshot) => snapshot.data == null
                        ? const SizedBox.shrink()
                        : Image.memory(
                            snapshot.data!,
                            height: 160,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                  ),
                _field(
                  _kind.title,
                  _kind.isLedger
                      ? loc.accountName
                      : _kind.isEntry
                      ? loc.description
                      : _kind.isEvent || _kind == OfflineRecordKind.social
                      ? loc.activityName
                      : loc.question,
                ),
                if (_kind.isEvent) ...[
                  _field(
                    'description',
                    loc.description,
                    required: false,
                    lines: 3,
                  ),
                  _field('location', loc.location, required: false),
                  _date(
                    'start_date',
                    '${loc.startDate} · ${loc.offlineDateFormat}',
                    required: _kind == OfflineRecordKind.calendar,
                  ),
                  _date(
                    'end_date',
                    '${loc.endDate} · ${loc.offlineDateFormat}',
                    required: false,
                  ),
                  _time('start_time', loc.startTime),
                  _time('end_time', loc.endTime),
                  for (final sub in _subEvents)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.subdirectory_arrow_right),
                      title: Text('${sub['name'] ?? ''}'),
                    ),
                  if (_kind == OfflineRecordKind.calendar)
                    CheckboxListTile(
                      title: Text(loc.eventCompleted),
                      value: _completed,
                      onChanged: _saving
                          ? null
                          : (value) =>
                                setState(() => _completed = value ?? false),
                    ),
                ],
                if (_kind.isLedger)
                  _field('category', loc.categoryLabel, required: false),
                if (_kind.isEntry) ...[
                  _date('date', loc.offlineDateFormat),
                  _field(
                    'value',
                    loc.recordValue,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    parse: (text) {
                      final value = _kind == OfflineRecordKind.pointsEntry
                          ? int.tryParse(text)
                          : num.tryParse(text);
                      return value != null && value.isFinite ? value : null;
                    },
                  ),
                ],
                if (_kind.needsCurrency)
                  _field(
                    _kind.isLedger ? 'main_currency' : 'currency',
                    loc.currencyLabel,
                    initialFallback: widget.defaultCurrency ?? 'TWD',
                    parse: (text) =>
                        RegExp(r'^[A-Z]{3}$').hasMatch(text.toUpperCase())
                        ? text.toUpperCase()
                        : null,
                  ),
                if (_kind.isQuestion && _kind != OfflineRecordKind.social) ...[
                  _field('answer', loc.correctAnswer, lines: 2),
                  _field('group', loc.questionGroup),
                  if (_kind == OfflineRecordKind.grammar)
                    _field('options', loc.offlineOptions),
                ],
                if (_kind == OfflineRecordKind.social) ...[
                  _field('scene', loc.description, lines: 3),
                  _field('category', loc.categoryLabel),
                  for (var i = 0; i < 3; i++)
                    _field(
                      'option_$i',
                      '${loc.answerOptions} ${i + 1}',
                      initialFallback: i < _choices.length
                          ? '${_choices[i]['option_text'] ?? ''}'
                          : '',
                    ),
                  DropdownButtonFormField<int>(
                    initialValue: _best,
                    decoration: InputDecoration(labelText: loc.correctAnswer),
                    items: [
                      for (var i = 0; i < 3; i++)
                        DropdownMenuItem(value: i, child: Text('${i + 1}')),
                    ],
                    onChanged: _saving ? null : (value) => _best = value ?? 0,
                  ),
                ],
                if (_kind.isQuestion)
                  _field(
                    'level',
                    loc.gameLevel,
                    initialFallback: '1',
                    keyboard: TextInputType.number,
                    parse: (text) {
                      final level = int.tryParse(text);
                      return level != null && level > 0 ? level : null;
                    },
                  ),
                if (_badDates) Text(loc.offlineInvalidValue),
                if (_failed) Text(loc.unknownError),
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
        FilledButton(onPressed: _saving ? null : _save, child: Text(loc.save)),
      ],
    );
  }

  Widget _date(String key, String label, {bool required = true}) => _field(
    key,
    label,
    initial: _dayLabel(widget.row?[key]),
    initialFallback: widget.row == null && required
        ? _dayLabel(DateTime.now())
        : '',
    required: required,
    keyboard: TextInputType.datetime,
    parse: (text) {
      final day = DateTime.tryParse(text);
      return day != null && DateFormat('yyyy-MM-dd').format(day) == text
          ? text
          : null;
    },
  );

  Widget _time(String key, String label) {
    final raw = widget.row?[key]?.toString() ?? '';
    return _field(
      key,
      '$label (HH:mm)',
      initial: raw.length >= 5 ? raw.substring(0, 5) : raw,
      required: false,
      keyboard: TextInputType.datetime,
      parse: (text) {
        final match = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(text);
        return match == null ? null : text;
      },
    );
  }

  Widget _field(
    String key,
    String label, {
    bool required = true,
    int lines = 1,
    String? initial,
    String initialFallback = '',
    TextInputType? keyboard,
    Object? Function(String)? parse,
  }) {
    final loc = AppLocalizations.of(context)!;
    final existing = initial ?? widget.row?[key]?.toString();
    return TextFormField(
      initialValue: existing == null || existing.isEmpty
          ? initialFallback
          : existing,
      decoration: InputDecoration(labelText: label),
      enabled: !_saving,
      maxLines: lines,
      keyboardType: keyboard,
      validator: (raw) {
        final text = raw?.trim() ?? '';
        if (text.isEmpty) return required ? loc.offlineInvalidValue : null;
        return parse != null && parse(text) == null
            ? loc.offlineInvalidValue
            : null;
      },
      onSaved: (raw) {
        final text = raw?.trim() ?? '';
        _fields[key] = parse == null
            ? text
            : text.isEmpty
            ? null
            : parse(text);
      },
    );
  }
}
