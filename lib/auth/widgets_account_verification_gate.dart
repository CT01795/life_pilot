import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_offline_access.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

/// Keep protected routes hidden while still allowing dialogs on the visible
/// verification screen (not on the hidden application navigator).
class AccountVerificationGate extends StatelessWidget {
  const AccountVerificationGate({
    required this.child,
    required this.onRetry,
    super.key,
  });

  final Widget child;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final blocked = context.select<ControllerAuth, bool>(
      (auth) =>
          auth.isLoggedIn &&
          !auth.isAnonymous &&
          !auth.isOfflineUnlocked &&
          auth.accountVerificationBlocked,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: blocked,
          child: ExcludeFocus(excluding: blocked, child: child),
        ),
        if (blocked)
          HeroControllerScope.none(
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => _VerificationPage(onRetry: onRetry),
              ),
            ),
          ),
      ],
    );
  }
}

class _VerificationPage extends StatelessWidget {
  const _VerificationPage({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final failed = context.select<ControllerAuth, bool>(
      (auth) => auth.accountVerificationFailed,
    );
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!failed) const CircularProgressIndicator(),
            if (!failed) const SizedBox(height: 16),
            Text(failed ? loc.accountVerificationFailed : loc.verifyingAccount),
            if (failed) TextButton(onPressed: onRetry, child: Text(loc.retry)),
            const OfflineAccessButton(),
          ],
        ),
      ),
    );
  }
}
