import 'package:flutter/material.dart';
import 'package:life_pilot/apps/page_settings.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';
import 'package:provider/provider.dart';

class WidgetsNewAccountStorageGuide extends StatefulWidget {
  const WidgetsNewAccountStorageGuide({super.key});

  @override
  State<WidgetsNewAccountStorageGuide> createState() =>
      _WidgetsNewAccountStorageGuideState();
}

class _WidgetsNewAccountStorageGuideState
    extends State<WidgetsNewAccountStorageGuide> {
  late final _auth = context.read<ControllerAuth>();
  late final _visible = _auth.shouldShowStorageSetupGuide();
  bool _dismissed = false;
  bool _busy = false;

  Future<void> _dismiss({required bool openSettings}) async {
    if (_busy) return;
    final scope = captureSignedInAccountRouteScope(_auth);
    if (!scope.isCurrent()) return;
    setState(() => _busy = true);
    try {
      await _auth.dismissStorageSetupGuide();
      if (!mounted || !scope.isCurrent()) return;
      setState(() => _dismissed = true);
      if (openSettings) await showDataStorageSettings(context, _auth);
    } catch (_) {
      if (mounted && scope.isCurrent()) {
        final loc = AppLocalizations.of(context)!;
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(loc.unknownError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = context.select<ControllerAuth, DataStorageLocation>(
      (auth) => auth.preferredStorage,
    );
    final loc = AppLocalizations.of(context)!;
    if (_dismissed) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: _visible,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${loc.dataStorageTitle} · ${location == DataStorageLocation.local ? loc.dataStorageLocal : loc.dataStorageCloud}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(loc.newAccountStorageGuide),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _dismiss(openSettings: false),
                      child: Text(loc.close),
                    ),
                    FilledButton.tonal(
                      onPressed: _busy
                          ? null
                          : () => _dismiss(openSettings: true),
                      child: Text(loc.dataStorageTitle),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
