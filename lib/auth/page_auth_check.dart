import 'package:flutter/material.dart';
import 'package:life_pilot/auth/widgets_offline_mode_badge.dart';
import 'package:life_pilot/auth/auth_gate.dart';
import 'package:life_pilot/auth/widgets_offline_access.dart';
import 'package:life_pilot/auth/model_auth_view.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/pages/home/widgets/page_selector_dropdown.dart';
import 'package:life_pilot/pages/home/widgets/user_menu_button.dart';
import 'package:life_pilot/utils/const.dart';
import 'package:life_pilot/utils/service/service_startup.dart';
import 'package:life_pilot/utils/widgets/widgets_language_toggle_dropdown.dart';
import 'package:provider/provider.dart';

class PageAuthCheck extends StatefulWidget {
  final Function(Locale) setLocale;

  const PageAuthCheck({super.key, required this.setLocale});

  @override
  State<PageAuthCheck> createState() => _PageAuthCheckState();
}

class _PageAuthCheckState extends State<PageAuthCheck> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await StartupService.initialize(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Selector<ModelAuthView, (bool, bool)>(
      selector: (_, auth) => (
        auth.isLoading,
        auth.isLoggedIn && !auth.isAnonymous && auth.accountVerificationBlocked,
      ),
      builder: (_, state, _) {
        final (loading, waitingForVerification) = state;
        if (loading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [CircularProgressIndicator(), OfflineAccessButton()],
              ),
            ),
          );
        }

        // AppView owns the verification overlay. Avoid mounting feature pages
        // underneath it, because their initState methods would otherwise start
        // protected requests before account validation succeeds.
        if (waitingForVerification) return const SizedBox.shrink();

        return const AuthGate();
      },
    );
  }
}

class MainPageBar extends StatelessWidget implements PreferredSizeWidget {
  const MainPageBar({
    super.key,
    this.pageSelector,
    this.accountAction,
    this.offlineAccount,
    this.bottom,
  });

  final Widget? pageSelector;
  final Widget? accountAction;
  final String? offlineAccount;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ModelAuthView>();
    final loc = AppLocalizations.of(context)!;
    final isSignedIn = auth.account?.isNotEmpty ?? false;
    final useCompactActions = MediaQuery.sizeOf(context).width < 520;

    return AppBar(
      bottom: bottom,
      backgroundColor: Theme.of(context).primaryColor,
      titleSpacing: 8,
      title: isSignedIn || pageSelector != null
          ? Tooltip(
              message: loc.pageSelectorTooltip,
              child: pageSelector ?? const PageSelectorDropdown(),
            )
          : Text(loc.appTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        if (offlineAccount case final String account)
          WidgetsOfflineModeBadge(account: account),
        Tooltip(
          message: loc.language,
          child: LanguageToggleDropdown(compact: useCompactActions),
        ),
        Gaps.w8,
        SizedBox(width: 52, child: accountAction ?? const UserMenuButton()),
        Gaps.w8,
      ],
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));
}
