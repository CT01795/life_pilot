import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

class OfflineAccessButton extends StatelessWidget {
  const OfflineAccessButton({super.key});

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.lock_outline),
    label: Text(AppLocalizations.of(context)!.offlineUseDevice),
    onPressed: () {
      final auth = context.read<ControllerAuth>();
      showDialog<void>(
        context: context,
        useRootNavigator: false,
        builder: (_) => _OfflineProfilePicker(auth: auth),
      );
    },
  );
}

class _OfflineProfilePicker extends StatefulWidget {
  const _OfflineProfilePicker({required this.auth});
  final ControllerAuth auth;

  @override
  State<_OfflineProfilePicker> createState() => _OfflineProfilePickerState();
}

class _OfflineProfilePickerState extends State<_OfflineProfilePicker> {
  late Future<List<OfflineProfile>> _available = widget.auth.offline.profiles
      .available();

  @override
  Widget build(BuildContext context) => FutureBuilder<List<OfflineProfile>>(
    future: _available,
    builder: (context, snapshot) {
      final profiles = snapshot.data;
      final loc = AppLocalizations.of(context)!;
      if (snapshot.connectionState == ConnectionState.done &&
          profiles != null &&
          profiles.isNotEmpty) {
        return _OfflinePinDialog(
          profiles: profiles,
          submit: widget.auth.offline.unlock,
          onlineSignInRequired: () => widget.auth.offline.onlineSignInRequired,
        );
      }
      return AlertDialog(
        title: Text(loc.offlineUseDevice),
        scrollable: true,
        content: snapshot.connectionState != ConnectionState.done
            ? const SizedBox.square(
                dimension: 36,
                child: Center(child: CircularProgressIndicator()),
              )
            : snapshot.hasError
            ? Text(loc.unknownError)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loc.offlineNoEligibleAccounts),
                  const SizedBox(height: 12),
                  Text(loc.offlinePinSetupDirections),
                ],
              ),
        actions: [
          if (snapshot.hasError)
            TextButton(
              onPressed: () => setState(() {
                _available = widget.auth.offline.profiles.available();
              }),
              child: Text(loc.retry),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(loc.close),
          ),
        ],
      );
    },
  );
}

class OfflineEnrollmentTile extends StatelessWidget {
  const OfflineEnrollmentTile({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<ControllerAuth>();
    if (!auth.canConfigureOfflinePin) return const SizedBox.shrink();
    final loc = AppLocalizations.of(context)!;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(loc.offlineSetPin),
            subtitle: Text(
              auth.canUseOfflinePin && !auth.canEnrollOffline
                  ? '可在斷網時使用此裝置的 Mina手冊；其他雲端模組不會開放。'
                  : loc.offlineSetupHint,
            ),
            onTap: () async {
              final saved = await showDialog<bool>(
                context: context,
                builder: (_) => _OfflinePinDialog(
                  profiles: const [],
                  submit: (_, pin) async {
                    await auth.enrollOffline(pin);
                    return true;
                  },
                ),
              );
              if (saved == true && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(loc.offlinePinSaved)));
              }
            },
          ),
          if (auth.canUseOfflinePin)
            ListTile(
              leading: const Icon(Icons.switch_account_outlined),
              title: Text(loc.offlineOnlineSwitch),
              onTap: () async {
                try {
                  await auth.switchOnlineAccount();
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(loc.logoutError)));
                  }
                }
              },
            ),
        ],
      ),
    );
  }
}

class _OfflinePinDialog extends StatefulWidget {
  const _OfflinePinDialog({
    required this.profiles,
    required this.submit,
    this.onlineSignInRequired,
  });
  final List<OfflineProfile> profiles;
  final Future<bool> Function(String, String) submit;
  final bool Function()? onlineSignInRequired;

  @override
  State<_OfflinePinDialog> createState() => _OfflinePinDialogState();
}

class _OfflinePinDialogState extends State<_OfflinePinDialog> {
  final _form = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _confirmation = TextEditingController();
  late var _account = widget.profiles.firstOrNull?.account ?? '';
  bool _busy = false;
  bool _failed = false;
  bool get _setup => widget.profiles.isEmpty;

  @override
  void dispose() {
    _pin.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final ok = await widget.submit(_account, _pin.text);
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, true);
        return;
      }
    } catch (_) {
      if (!mounted) return;
    }
    if (!mounted) return;
    _pin.clear();
    _confirmation.clear();
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(_setup ? loc.offlineSetPin : loc.offlineUseDevice),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_setup) Text(loc.offlineSetupHint),
              if (!_setup)
                DropdownButtonFormField<String>(
                  initialValue: _account,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: loc.selectAccount),
                  items: [
                    for (final profile in widget.profiles)
                      DropdownMenuItem(
                        value: profile.account,
                        child: Text(
                          profile.account,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          _account = value ?? '';
                          _pin.clear();
                        },
                ),
              _pinField(loc, _pin, loc.offlinePin),
              if (_setup) _pinField(loc, _confirmation, loc.offlineConfirmPin),
              if (_failed)
                Text(
                  _setup
                      ? loc.offlineSetupFailed
                      : widget.onlineSignInRequired?.call() == true
                      ? loc.offlineReconnectHint
                      : loc.offlineUnlockFailed,
                ),
              if (!_setup) ...[
                const SizedBox(height: 12),
                Text(loc.offlinePinSetupDirections),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(loc.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_setup ? loc.save : loc.confirm),
        ),
      ],
    );
  }

  Widget _pinField(
    AppLocalizations loc,
    TextEditingController controller,
    String label,
  ) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    keyboardType: TextInputType.number,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(12),
    ],
    obscureText: true,
    enableSuggestions: false,
    autocorrect: false,
    enabled: !_busy,
    validator: (value) =>
        (value?.length ?? 0) < 8 ||
            (identical(controller, _confirmation) && value != _pin.text)
        ? loc.offlineInvalidValue
        : null,
  );
}
