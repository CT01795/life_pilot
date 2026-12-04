import 'package:flutter/widgets.dart';

typedef DashboardLedgerPreviewState<T> = ({
  List<T> rows,
  bool loading,
  bool failed,
});

/// The caller keys the view by its data scope (owner, account and currency).
/// New reads replace only the loading/error state until there is fresh data.
class DashboardLedgerPreview<T> extends StatefulWidget {
  const DashboardLedgerPreview({
    super.key,
    required this.future,
    required this.builder,
  });

  final Future<List<T>>? future;
  final Widget Function(BuildContext, DashboardLedgerPreviewState<T>) builder;

  @override
  State<DashboardLedgerPreview<T>> createState() =>
      _DashboardLedgerPreviewState<T>();
}

class _DashboardLedgerPreviewState<T> extends State<DashboardLedgerPreview<T>> {
  List<T> _rows = [];
  bool _loading = false;
  bool _failed = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(DashboardLedgerPreview<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.future, widget.future)) _subscribe();
  }

  void _subscribe() {
    final revision = ++_revision;
    final future = widget.future;
    _loading = future != null;
    _failed = false;
    if (future == null) return;
    future.then<void>(
      (rows) {
        if (!mounted || _revision != revision) return;
        setState(() {
          _rows = rows;
          _loading = false;
        });
      },
      onError: (Object _, StackTrace _) {
        if (!mounted || _revision != revision) return;
        setState(() {
          _failed = true;
          _loading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, (
    rows: widget.future == null ? const [] : _rows,
    loading: _loading,
    failed: _failed,
  ));
}
