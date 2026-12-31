import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_private_feature_access.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class WidgetsPrivateFeatureSettings extends StatefulWidget {
  const WidgetsPrivateFeatureSettings({super.key});

  @override
  State<WidgetsPrivateFeatureSettings> createState() =>
      _WidgetsPrivateFeatureSettingsState();
}

class _WidgetsPrivateFeatureSettingsState
    extends State<WidgetsPrivateFeatureSettings> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _save(PrivateFeature feature, bool enabled) async {
    if (_saving) return;
    final auth = context.read<ControllerAuth>();
    final scope = captureSignedInAccountRouteScope(auth);
    if (!scope.isCurrent() || !auth.privateFeatures.canManage) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await auth.setPrivateFeatureAdminAccess(feature, enabled);
    } catch (_) {
      if (mounted && scope.isCurrent()) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = context.select<ControllerAuth, PrivateFeatureAccess>(
      (auth) => auth.privateFeatures,
    );
    if (!access.canManage) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Divider(),
        Text(
          loc.privateFeatureAccessTitle,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Text(loc.privateFeatureAccessDescription),
        for (final (feature, label) in [
          (PrivateFeature.stock, loc.privateFeatureStockForAdmins),
          (PrivateFeature.handbook, loc.privateFeatureHandbookForAdmins),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: access.administratorsAllowed(feature),
            onChanged: _saving ? null : (value) => _save(feature, value),
          ),
        if (_saving) const LinearProgressIndicator(),
        if (_failed)
          Text(
            loc.privateFeatureAccessSaveFailed,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
