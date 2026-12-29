import 'package:flutter/material.dart';
import 'package:life_pilot/game/game_public_labels.dart';
import 'package:life_pilot/game/model_game_round_result.dart';
import 'package:life_pilot/game/widgets_game_notebook_card.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/utils/widgets/notebook_palette.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

class GameExitGuard extends StatefulWidget {
  const GameExitGuard({super.key, required this.identity, required this.child});

  final GameRoundIdentity identity;
  final Widget child;

  @override
  State<GameExitGuard> createState() => _GameExitGuardState();
}

class _GameExitGuardState extends State<GameExitGuard> {
  bool _isConfirming = false;
  _GameExitDetailsState? details;

  Future<void> _handlePop(bool didPop, Object? result) async {
    if (didPop || _isConfirming) return;
    final route = ModalRoute.of(context);
    final source =
        WidgetsRouteScope.maybeOf(context) ??
        (changes: const AlwaysStoppedAnimation(false), isCurrent: () => true);
    bool ownsCurrentRoute() =>
        mounted && route?.isCurrent == true && source.isCurrent();
    if (!ownsCurrentRoute()) return;

    // Normal round completion keeps its established return signal.
    if (result == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (ownsCurrentRoute()) Navigator.pop(context, true);
      });
      return;
    }

    _isConfirming = true;
    try {
      await runWithSourceRouteScope(context, source, (scope) async {
        final round = details?.widget;
        final score = round?.readScore();
        final resume = round?.pause?.call();
        bool left = false;
        try {
          final leave = await showProtectedDialog<bool>(
            context: context,
            scope: scope,
            builder: (_) =>
                _GameExitNotebook(identity: widget.identity, score: score),
          );
          if (leave == true && scope.isCurrent() && ownsCurrentRoute()) {
            left = true;
            // Preserve the ordinary progress refresh, unless the launch
            // failed before play and explicitly requested no refresh.
            Navigator.pop(context, result != false);
          }
        } finally {
          if (!left && scope.isCurrent()) resume?.call();
        }
      });
    } finally {
      _isConfirming = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<bool>(
    canPop: false,
    onPopInvokedWithResult: _handlePop,
    child: _GameExitScope(guard: this, child: widget.child),
  );
}

class _GameExitScope extends InheritedWidget {
  const _GameExitScope({required this.guard, required super.child});
  final _GameExitGuardState guard;

  @override
  bool updateShouldNotify(_GameExitScope oldWidget) => guard != oldWidget.guard;
}

/// Exposes only the existing round's in-memory score to the shared dialog.
/// The callback is read on demand; it does not listen or trigger a load.
class GameExitDetails extends StatefulWidget {
  const GameExitDetails({
    super.key,
    required this.readScore,
    required this.child,
    this.pause,
  });

  final num? Function() readScore;
  final VoidCallback? Function()? pause;
  final Widget child;

  @override
  State<GameExitDetails> createState() => _GameExitDetailsState();
}

class _GameExitDetailsState extends State<GameExitDetails> {
  _GameExitGuardState? _guard;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final guard = context
        .dependOnInheritedWidgetOfExactType<_GameExitScope>()
        ?.guard;
    if (guard == _guard) return;
    _detach();
    _guard = guard;
    guard?.details = this;
  }

  void _detach() {
    final guard = _guard;
    if (guard != null && identical(guard.details, this)) guard.details = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _GameExitNotebook extends StatelessWidget {
  const _GameExitNotebook({required this.identity, required this.score});
  final GameRoundIdentity identity;
  final num? score;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final progress = score;
    return AlertDialog(
      backgroundColor: notebookPaper(context),
      title: Text(loc.gameExitTitle),
      scrollable: true,
      content: GameNotebookCard(
        icon: Icons.flag_outlined,
        title: publicGameLabel(loc, identity.gameName),
        tone: DashboardNotebookTone.honey,
        children: [
          Text(
            identity.level > 0
                ? '${loc.gameLevel} ${identity.level}'
                : loc.gameRoundBonus,
          ),
          Text(
            progress == null
                ? loc.gameExitScoreUnavailable
                : loc.gameExitRoundScore(progress),
          ),
          const SizedBox(height: 10),
          Text(loc.gameExitRestartNotice),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(loc.gameExitLeave),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, false),
          child: Text(loc.gameExitKeepPlaying),
        ),
      ],
    );
  }
}
