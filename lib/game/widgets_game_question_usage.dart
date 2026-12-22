import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/game/controller_game_question_usage.dart';
import 'package:life_pilot/game/service_game.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/subscription/widgets_subscription_usage.dart';
import 'package:life_pilot/utils/widgets/widgets_load_error.dart';
import 'package:provider/provider.dart';

class WidgetsGameQuestionUsage extends StatelessWidget {
  const WidgetsGameQuestionUsage({super.key, this.service, this.refresh});

  final ServiceGame? service;
  final ControllerGameQuestionUsageRefresh? refresh;

  @override
  Widget build(BuildContext context) {
    final pinOffline = service?.isOfflineQuestionManagement == true;
    final state = ControllerGameQuestionUsage.resolve(
      pinOffline ? null : context.watch<ControllerAuth?>(),
      pinOffline: pinOffline,
    );
    final banner = switch (state.mode) {
      GameQuestionUsageMode.hidden => const SizedBox.shrink(),
      GameQuestionUsageMode.cloud => SubscriptionUsageBanner.fromUsage(
        state.usage,
      ),
      GameQuestionUsageMode.device => ListTile(
        leading: const Icon(Icons.smartphone_outlined),
        title: Text(
          AppLocalizations.of(
            context,
          )!.subscriptionLocalUsage(state.usage!.used),
        ),
      ),
    };
    final followUp = refresh;
    if (pinOffline || followUp == null) return banner;
    return ListenableBuilder(
      listenable: followUp,
      child: banner,
      builder: (_, child) => followUp.failed
          ? Column(
              children: [
                child!,
                WidgetsLoadError(onRetry: followUp.retry),
              ],
            )
          : child!,
    );
  }
}
