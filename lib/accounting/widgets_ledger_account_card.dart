import 'package:flutter/material.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';

/// One account-card layout. Callers supply the data and permitted actions.
class WidgetsLedgerAccountCard extends StatefulWidget {
  const WidgetsLedgerAccountCard({
    required this.title,
    required this.image,
    required this.totals,
    required this.onOpen,
    this.belowTotals,
    this.actions = const [],
    this.points = false,
    this.shared = false,
    this.unit,
    this.onChangeImage,
    super.key,
  });

  final String title;
  final Widget image;
  final Widget totals;
  final Widget? belowTotals;
  final VoidCallback onOpen;
  final List<Widget> actions;
  final bool points, shared;
  final String? unit;
  final Future<void> Function()? onChangeImage;

  @override
  State<WidgetsLedgerAccountCard> createState() =>
      _WidgetsLedgerAccountCardState();
}

class _WidgetsLedgerAccountCardState extends State<WidgetsLedgerAccountCard> {
  bool _expanded = false;
  bool _changing = false;

  Future<void> _changeImage() async {
    final change = widget.onChangeImage;
    if (_changing || change == null) return;
    setState(() => _changing = true);
    try {
      await change();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.unknownError)),
        );
      }
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ink =
        (widget.points
                ? DashboardNotebookTone.lilac
                : DashboardNotebookTone.honey)
            .accent(context);
    final unit = widget.unit?.trim();
    final hasActions =
        widget.actions.isNotEmpty || widget.onChangeImage != null;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      color: notebookPaper(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: ink.withValues(alpha: .24)),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: widget.onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  widget.image,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (widget.shared ||
                            (unit != null && unit.isNotEmpty)) ...[
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              if (widget.shared)
                                _AccountBadge(
                                  icon: Icons.group_outlined,
                                  label: loc.ledgerSharedAccount,
                                  ink: ink,
                                ),
                              if (unit != null && unit.isNotEmpty)
                                _AccountBadge(label: unit, ink: ink),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(Icons.chevron_right, color: ink),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DefaultTextStyle.merge(
                style: theme.textTheme.bodyMedium,
                child: widget.totals,
              ),
              ?widget.belowTotals,
              if (hasActions)
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.more_horiz,
                    ),
                    label: Text(
                      _expanded ? loc.collapseSection : loc.moreActions,
                    ),
                  ),
                ),
              if (hasActions && _expanded)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Divider(height: 1),
                    if (widget.onChangeImage != null)
                      ListTile(
                        leading: _changing
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.add_photo_alternate_outlined),
                        title: Text(loc.changeAccountImage),
                        onTap: _changing ? null : _changeImage,
                      ),
                    ...widget.actions,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountBadge extends StatelessWidget {
  const _AccountBadge({this.icon, required this.label, required this.ink});
  final IconData? icon;
  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: ink.withValues(alpha: .10),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Wrap(
        spacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (icon case final glyph?)
            ExcludeSemantics(child: Icon(glyph, size: 16, color: ink)),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: ink),
          ),
        ],
      ),
    ),
  );
}
