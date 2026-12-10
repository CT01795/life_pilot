import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_registration_storage.dart';
import 'package:life_pilot/l10n/app_localizations.dart';
import 'package:life_pilot/local_storage/local_data_store.dart';

class WidgetsAdminRegistrationStorage extends StatefulWidget {
  const WidgetsAdminRegistrationStorage({
    super.key,
    required this.controller,
    required this.disabled,
  });

  final ControllerRegistrationStorage controller;
  final bool disabled;

  @override
  State<WidgetsAdminRegistrationStorage> createState() =>
      _WidgetsAdminRegistrationStorageState();
}

class _WidgetsAdminRegistrationStorageState
    extends State<WidgetsAdminRegistrationStorage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final loc = AppLocalizations.of(context)!;
      final controller = widget.controller;
      final disabled = widget.disabled || controller.busy;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(loc.adminNewAccountStorageGuide),
          const SizedBox(height: 8),
          if (controller.busy) const LinearProgressIndicator(),
          DropdownButtonFormField<DataStorageLocation>(
            key: ValueKey(controller.selected),
            initialValue: controller.selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: loc.adminNewAccountStorageDefault,
            ),
            onChanged: disabled || controller.saved == null
                ? null
                : (value) {
                    if (value != null) controller.select(value);
                  },
            items: [
              DropdownMenuItem(
                value: DataStorageLocation.local,
                child: Text(loc.dataStorageLocal),
              ),
              DropdownMenuItem(
                value: DataStorageLocation.cloud,
                child: Text(loc.dataStorageCloud),
              ),
            ],
          ),
          if (controller.failed)
            Text(
              loc.unknownError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (controller.saved == null && controller.failed)
            TextButton(
              onPressed: disabled ? null : controller.load,
              child: Text(loc.retry),
            )
          else
            TextButton(
              onPressed: disabled || controller.selected == controller.saved
                  ? null
                  : controller.save,
              child: Text(loc.save),
            ),
        ],
      );
    },
  );
}
