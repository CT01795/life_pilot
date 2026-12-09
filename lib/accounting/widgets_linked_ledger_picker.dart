import 'dart:async';

import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/enum.dart';
import 'package:life_pilot/utils/widgets/widgets_ledger_account_form.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:life_pilot/utils/widgets/widgets_load_more.dart';

typedef LinkedLedgerLoader<T> =
    Future<List<T>> Function(
      AccountCategory category,
      String search,
      int offset,
      int limit,
    );

Future<T?> showLinkedLedgerPicker<T>(
  BuildContext context, {
  required bool points,
  required LinkedLedgerLoader<T> load,
  required Future<T> Function(LedgerAccountDraft) create,
  required String Function(T) idOf,
  required String Function(T) nameOf,
  required bool Function() isCurrent,
  Listenable? lease,
}) => showDialog<T>(
  context: context,
  builder: (_) {
    final picker = _LinkedLedgerPicker<T>(
      points: points,
      load: load,
      create: create,
      idOf: idOf,
      nameOf: nameOf,
      isCurrent: isCurrent,
      lease: lease,
    );
    return lease == null
        ? picker
        : WidgetsRouteScope(
            changes: lease,
            isCurrent: isCurrent,
            child: picker,
          );
  },
);

class _LinkedLedgerPicker<T> extends StatefulWidget {
  const _LinkedLedgerPicker({
    required this.points,
    required this.load,
    required this.create,
    required this.idOf,
    required this.nameOf,
    required this.isCurrent,
    this.lease,
  });
  final bool points;
  final LinkedLedgerLoader<T> load;
  final Future<T> Function(LedgerAccountDraft) create;
  final String Function(T) idOf, nameOf;
  final bool Function() isCurrent;
  final Listenable? lease;

  @override
  State<_LinkedLedgerPicker<T>> createState() => _LinkedLedgerPickerState<T>();
}

class _LinkedLedgerPickerState<T> extends State<_LinkedLedgerPicker<T>> {
  static const _pageSize = 20;
  final _search = TextEditingController();
  final _scroll = ScrollController();
  AccountCategory _category = AccountCategory.personal;
  Timer? _debounce;
  int _generation = 0, _offset = 0;
  final _rows = <T>[];
  bool _loading = true, _failed = false, _more = false, _creating = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read(0, _generation));
  }

  bool _current(int generation) =>
      mounted && generation == _generation && widget.isCurrent();

  void _reset({bool debounce = false}) {
    _debounce?.cancel();
    final generation = ++_generation;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _rows.clear();
      _offset = 0;
      _loading = true;
      _failed = false;
      _more = false;
    });
    if (debounce) {
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => _read(0, generation),
      );
    } else {
      unawaited(_read(0, generation));
    }
  }

  Future<void> _read(int offset, int generation) async {
    if (!_current(generation)) return;
    setState(() => _loading = true);
    try {
      final result = await widget.load(
        _category,
        _search.text.trim(),
        offset,
        _pageSize + 1,
      );
      if (!_current(generation)) return;
      setState(() {
        final ids = _rows.map(widget.idOf).toSet();
        _rows.addAll(
          result.take(_pageSize).where((row) => ids.add(widget.idOf(row))),
        );
        _offset = offset + _pageSize;
        _more = result.length > _pageSize;
        _failed = false;
      });
    } catch (_) {
      if (!_current(generation)) return;
      if (offset > 0) rethrow; // The footer presents its own retry.
      setState(() => _failed = true);
    } finally {
      if (_current(generation)) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    if (_creating || !widget.isCurrent()) return;
    final generation = _generation;
    final category = _category;
    setState(() => _creating = true);
    try {
      T? created;
      final lease = widget.lease;
      final saved = await Navigator.of(context, rootNavigator: true).push(
        protectedDialogRoute<bool>(
          context: context,
          scope: lease == null
              ? null
              : (changes: lease, isCurrent: () => _current(generation)),
          builder: (_) => WidgetsLedgerAccountForm(
            category: category,
            isPoints: widget.points,
            editCategory: true,
            editCurrency: !widget.points,
            onSave: (draft) async {
              if (!_current(generation)) {
                throw StateError('Account scope changed');
              }
              created = await widget.create(draft);
            },
          ),
        ),
      );
      if (saved == true && created != null && _current(generation)) {
        Navigator.pop(context, created);
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(loc.selectAccount),
      content: SizedBox(
        width: 420,
        height: MediaQuery.sizeOf(context).height * 0.50,
        child: Column(
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final (category, label) in [
                  (AccountCategory.personal, loc.accountPersonal),
                  (
                    AccountCategory.project,
                    widget.points ? loc.pointGroup : loc.accountProject,
                  ),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: category == _category,
                    onSelected: _creating
                        ? null
                        : (_) {
                            if (_category == category) return;
                            _category = category;
                            _reset();
                          },
                  ),
              ],
            ),
            TextField(
              controller: _search,
              enabled: !_creating,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: loc.search,
              ),
              onChanged: (_) => _reset(debounce: true),
            ),
            Expanded(
              child: _rows.isEmpty
                  ? Center(
                      child: _loading
                          ? const CircularProgressIndicator()
                          : _failed
                          ? TextButton(
                              onPressed: _reset,
                              child: Text(loc.retry),
                            )
                          : Text(loc.accountListEmpty),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      itemCount: _rows.length + 1,
                      itemBuilder: (_, index) {
                        if (index == _rows.length) {
                          return WidgetsLoadMore(
                            hasMore: _more,
                            loading: _loading,
                            count: _rows.length,
                            scope: _generation,
                            enabled: !_creating,
                            onLoadMore: () => _read(_offset, _generation),
                          );
                        }
                        final row = _rows[index];
                        return ListTile(
                          title: Text(widget.nameOf(row)),
                          onTap: _creating
                              ? null
                              : () {
                                  if (widget.isCurrent()) {
                                    Navigator.pop(context, row);
                                  }
                                },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _creating ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        TextButton.icon(
          onPressed: _creating ? null : _create,
          icon: const Icon(Icons.add),
          label: Text(loc.accountNew),
        ),
      ],
    );
  }
}
