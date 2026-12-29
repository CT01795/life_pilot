import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/event/page_recommendation_review.dart';
import 'package:life_pilot/event/repository_recommendation_review.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _reason(AppLocalizations loc, String action) => switch (action) {
  'copyright' => loc.recommendationReportCopyright,
  'inappropriate' => loc.recommendationReportInappropriate,
  _ => loc.recommendationBlockAuthor,
};

class RecommendationModerationButton extends StatelessWidget {
  const RecommendationModerationButton({
    super.key,
    required this.kind,
    required this.id,
    required this.onChanged,
  });

  final String kind;
  final String id;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return PopupMenuButton<String>(
      icon: const Icon(Icons.flag_outlined),
      tooltip: loc.recommendationReport,
      onSelected: (action) => _submit(context, action),
      itemBuilder: (_) => [
        for (final action in ['copyright', 'inappropriate', 'block'])
          PopupMenuItem(value: action, child: Text(_reason(loc, action))),
      ],
    );
  }

  Future<void> _submit(BuildContext context, String action) async {
    final auth = context.read<ControllerAuth>();
    final scope = captureSignedInAccountRouteScope(auth);
    final loc = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(_reason(loc, action)),
        content: Text(
          action == 'block'
              ? loc.recommendationBlockExplanation
              : loc.recommendationReportExplanation,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(loc.continueLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted || !scope.isCurrent()) return;
    try {
      await supabase.rpc(
        'submit_recommendation_moderation',
        params: {'p_kind': kind, 'p_item_id': id, 'p_action': action},
      );
    } catch (error) {
      if (context.mounted && scope.isCurrent()) {
        final duplicate =
            error is PostgrestException &&
            error.message == 'recommendation_already_reported';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              duplicate
                  ? loc.recommendationAlreadyReported
                  : loc.recommendationModerationFailed,
            ),
          ),
        );
      }
      return;
    }
    if (!context.mounted || !scope.isCurrent()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          action == 'block'
              ? loc.recommendationAuthorBlocked
              : loc.recommendationReportSent,
        ),
      ),
    );
    await onChanged();
  }
}

class RecommendationModerationPage extends StatefulWidget {
  const RecommendationModerationPage({
    super.key,
    required this.reports,
    this.postingSuspensions = false,
  });

  final bool reports;
  final bool postingSuspensions;

  @override
  State<RecommendationModerationPage> createState() => _ModerationPageState();
}

class _ModerationPageState extends State<RecommendationModerationPage> {
  late final RouteViewScope _scope;
  late Future<List<Map<String, dynamic>>> _rows;
  bool _busy = false;
  bool get _showReports => widget.reports && !widget.postingSuspensions;

  @override
  void initState() {
    super.initState();
    final auth = context.read<ControllerAuth>();
    final current = captureSignedInAccountRouteScope(auth);
    _scope = (
      changes: auth,
      isCurrent: () =>
          current.isCurrent() &&
          (!(widget.reports || widget.postingSuspensions) || auth.isSysAdmin),
    );
    if (!_showReports) _rows = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    if (!_scope.isCurrent()) return [];
    final result = await supabase.rpc(
      widget.postingSuspensions
          ? 'admin_list_recommendation_posting_suspensions'
          : 'list_my_recommendation_blocks',
    );
    return (result as List).cast<Map<String, dynamic>>();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !_scope.isCurrent()) return;
    final loc = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && _scope.isCurrent()) setState(() => _rows = _load());
    } catch (_) {
      if (mounted && _scope.isCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(loc.recommendationModerationFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setSuspended(String author, bool suspended) async {
    if (_busy || !_scope.isCurrent()) return;
    final loc = AppLocalizations.of(context)!;
    final label = suspended
        ? loc.recommendationSuspendPosting
        : loc.recommendationRestorePosting;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(label),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(loc.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(label),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _run(() async {
      await supabase.rpc(
        'admin_set_recommendation_posting_suspension',
        params: {'p_author': author, 'p_suspended': suspended},
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    if (_showReports) {
      return PageRecommendationReview(
        scope: inheritRouteViewScope(context, _scope),
        repository: RepositoryRecommendationReview(supabase),
      );
    }
    return ListenableBuilder(
      listenable: _scope.changes,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            widget.postingSuspensions
                ? loc.recommendationPostingSuspensions
                : loc.recommendationBlockedAuthors,
          ),
        ),
        body: !_scope.isCurrent()
            ? const SizedBox.shrink()
            : FutureBuilder(
                future: _rows,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton(
                        onPressed: () => setState(() => _rows = _load()),
                        child: Text(loc.retry),
                      ),
                    );
                  }
                  final rows = snapshot.data ?? [];
                  if (rows.isEmpty) {
                    return Center(child: Text(loc.noInfoAvailable));
                  }
                  return ListView(
                    children: [
                      for (final row in rows)
                        ListTile(
                          title: Text(row['label'] as String),
                          trailing: TextButton(
                            onPressed: _busy
                                ? null
                                : () {
                                    final id = row['id'] as String;
                                    if (widget.postingSuspensions) {
                                      _setSuspended(id, false);
                                    } else {
                                      _run(() async {
                                        await supabase.rpc(
                                          'remove_my_recommendation_block',
                                          params: {'p_id': id},
                                        );
                                      });
                                    }
                                  },
                            child: Text(
                              widget.postingSuspensions
                                  ? loc.recommendationRestorePosting
                                  : loc.recommendationUnblock,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

Future<void> editRecommendationReusePermission(
  BuildContext context, {
  required String kind,
  required String id,
  required String? credit,
  required Future<void> Function() onChanged,
}) async {
  final auth = context.read<ControllerAuth>();
  final scope = captureSignedInAccountRouteScope(auth);
  if (!auth.isSysAdmin || !scope.isCurrent()) return;
  final loc = AppLocalizations.of(context)!;
  var evidence = '';
  var attribution = credit ?? '';
  final form = GlobalKey<FormState>();
  final result = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(loc.recommendationReusePermission),
      content: Form(
        key: form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(loc.recommendationReuseHelp),
              TextFormField(
                maxLength: 2000,
                onChanged: (value) => evidence = value.trim(),
                decoration: InputDecoration(
                  labelText: loc.recommendationReuseEvidence,
                ),
                validator: (_) =>
                    evidence.isEmpty ? loc.recommendationReuseRequired : null,
              ),
              TextFormField(
                initialValue: credit,
                maxLength: 500,
                onChanged: (value) => attribution = value.trim(),
                decoration: InputDecoration(
                  labelText: loc.recommendationReuseCredit,
                ),
                validator: (_) => attribution.isEmpty
                    ? loc.recommendationReuseRequired
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(loc.cancel),
        ),
        if (credit?.isNotEmpty == true)
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(loc.recommendationRevokeReuse),
          ),
        FilledButton(
          onPressed: () {
            if (form.currentState?.validate() == true) {
              Navigator.pop(dialog, true);
            }
          },
          child: Text(loc.save),
        ),
      ],
    ),
  );
  if (result == null ||
      !context.mounted ||
      !scope.isCurrent() ||
      !auth.isSysAdmin) {
    return;
  }
  try {
    await supabase.rpc(
      'admin_set_recommendation_reuse_permission',
      params: {
        'p_kind': kind,
        'p_item_id': id,
        'p_evidence': result ? evidence : null,
        'p_credit': result ? attribution : null,
      },
    );
    if (context.mounted && scope.isCurrent()) await onChanged();
  } catch (_) {
    if (context.mounted && scope.isCurrent()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.recommendationModerationFailed)),
      );
    }
  }
}
