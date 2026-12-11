import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/family_handbook/controller_family_handbook.dart';
import 'package:life_pilot/family_handbook/family_database.dart';
import 'package:life_pilot/family_handbook/page_family_handbook.dart';
import 'package:life_pilot/family_handbook/repository_family_cloud.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> openAdminFamilyHandbook(
  BuildContext context,
  ControllerAuth auth,
) async {
  final user = supabase.auth.currentUser;
  if (user == null) return;
  final scope = captureSignedInAccountRouteScope(auth);
  bool valid() =>
      scope.isCurrent() &&
      !auth.isAnonymous &&
      !auth.accountVerificationBlocked &&
      auth.isSysAdmin &&
      supabase.auth.currentUser?.id == user.id;
  if (!valid()) return;
  final cloud = RepositoryFamilyCloud(supabase, user.id);
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => WidgetsRouteScope(
        changes: auth,
        isCurrent: valid,
        child: _FamilyHandbookHost(
          userId: user.id,
          access: auth,
          valid: valid,
          cloud: cloud,
        ),
      ),
    ),
  );
}

Future<void> openOfflineFamilyHandbook(
  BuildContext context,
  ControllerOfflineAccess access,
  OfflineProfile profile,
) async {
  if (!_offlineAllowed(access, profile)) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => OfflineFamilyHandbook(access: access, profile: profile),
    ),
  );
}

bool _offlineAllowed(ControllerOfflineAccess access, OfflineProfile profile) =>
    !access.notifierDisposed &&
    identical(access.active, profile) &&
    profile.userId.isNotEmpty &&
    profile.validAt(DateTime.now()) &&
    profile.allowsModule(OfflineProfile.familyHandbook);

class OfflineFamilyHandbook extends StatelessWidget {
  const OfflineFamilyHandbook({
    super.key,
    required this.access,
    required this.profile,
  });

  final ControllerOfflineAccess access;
  final OfflineProfile profile;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: access,
    builder: (context, _) {
      bool valid() => _offlineAllowed(access, profile);
      if (!valid()) return const SizedBox.shrink();
      return _FamilyHandbookHost(
        userId: profile.userId,
        access: access,
        valid: valid,
        confirmAccess: () => access.confirmActive(profile),
        onLockAccount: access.lock,
      );
    },
  );
}

class _FamilyHandbookHost extends StatefulWidget {
  const _FamilyHandbookHost({
    required this.userId,
    required this.access,
    required this.valid,
    this.confirmAccess,
    this.onLockAccount,
    this.cloud,
  });
  final String userId;
  final Listenable access;
  final bool Function() valid;
  final Future<void> Function()? confirmAccess;
  final VoidCallback? onLockAccount;
  final FamilyVaultStore? cloud;

  @override
  State<_FamilyHandbookHost> createState() => _FamilyHandbookHostState();
}

class _FamilyHandbookHostState extends State<_FamilyHandbookHost> {
  late final _owner = sha256
      .convert(utf8.encode('family-handbook/${widget.userId}'))
      .toString();
  late final _device = RepositoryFamilyDevice(familyDatabase, _owner);
  late final _controller = ControllerFamilyHandbook(
    repository: RepositoryFamilyVault(
      _owner,
      _device,
      _device,
      cloud: widget.cloud,
    ),
    authorized: () => widget.valid(),
    confirmAccess: widget.confirmAccess,
    exportFile: _saveFile,
  );

  Future<String?> _saveFile(String filename, Uint8List bytes) => FilePicker
      .platform
      .saveFile(dialogTitle: '選擇手冊匯出檔案的保存位置', fileName: filename, bytes: bytes);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PageFamilyHandbook(
    controller: _controller,
    accessChanges: widget.access,
    isAuthorized: widget.valid,
    onLockAccount: widget.onLockAccount,
  );
}
