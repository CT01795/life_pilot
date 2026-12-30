import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:life_pilot/auth/controller_auth.dart';
import 'package:life_pilot/auth/controller_offline_access.dart';
import 'package:life_pilot/auth/model_offline_profile.dart';
import 'package:life_pilot/auth/model_family_handbook_access.dart';
import 'package:life_pilot/auth/service_account_security.dart';
import 'package:life_pilot/auth/widgets_personal_data_route_scope.dart';
import 'package:life_pilot/family_handbook/controller_family_handbook.dart';
import 'package:life_pilot/family_handbook/controller_family_recovery.dart';
import 'package:life_pilot/family_handbook/family_database.dart';
import 'package:life_pilot/family_handbook/model_family_handbook.dart';
import 'package:life_pilot/family_handbook/page_family_handbook.dart';
import 'package:life_pilot/family_handbook/page_family_recovery.dart';
import 'package:life_pilot/family_handbook/repository_family_cloud.dart';
import 'package:life_pilot/family_handbook/repository_family_device.dart';
import 'package:life_pilot/family_handbook/repository_family_vault.dart';
import 'package:life_pilot/family_handbook/service_family_recovery.dart';
import 'package:life_pilot/utils/supabase.dart';
import 'package:life_pilot/utils/widgets/widgets_route_scope.dart';

Future<void> openFamilyHandbook(
  BuildContext context,
  ControllerAuth auth,
) async {
  if (!auth.canOpenFamilyHandbook) return;
  final user = supabase.auth.currentUser;
  if (user == null || !FamilyHandbookAccess.matchesAccount(user.email)) return;
  final scope = captureSignedInAccountRouteScope(auth);
  bool valid() =>
      scope.isCurrent() &&
      auth.canOpenFamilyHandbook &&
      FamilyHandbookAccess.matchesAccount(supabase.auth.currentUser?.email) &&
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
          online: true,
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
    this.isDeviceCopy = false,
    this.online = false,
  });
  final String userId;
  final Listenable access;
  final bool Function() valid;
  final Future<void> Function()? confirmAccess;
  final VoidCallback? onLockAccount;
  final FamilyVaultStore? cloud;
  final bool isDeviceCopy;
  final bool online;

  @override
  State<_FamilyHandbookHost> createState() => _FamilyHandbookHostState();
}

class _FamilyHandbookHostState extends State<_FamilyHandbookHost> {
  late final _owner = sha256
      .convert(utf8.encode('family-handbook/${widget.userId}'))
      .toString();
  late final _device = RepositoryFamilyDevice(
    familyDatabase,
    widget.isDeviceCopy ? _copyOwner : _owner,
  );
  late final _copyOwner = '$_owner/copy-v1';
  late final _copyDevice = RepositoryFamilyDevice(familyDatabase, _copyOwner);
  late final _copyVault = RepositoryFamilyVault(
    _copyOwner,
    _copyDevice,
    _copyDevice,
  );
  late final _vault = widget.isDeviceCopy
      ? _copyVault
      : RepositoryFamilyVault(_owner, _device, _device, cloud: widget.cloud);
  ControllerFamilyRecovery _recovery(bool copy) => ControllerFamilyRecovery(
    copy ? _copyVault : _vault,
    ServiceFamilyRecoveryDevice(copy ? _copyOwner : _vault.owner),
    ServiceFamilyRecoveryReview(supabase, widget.userId),
  );
  late final _controller = ControllerFamilyHandbook(
    repository: _vault,
    authorized: () => widget.valid(),
    confirmAccess: widget.confirmAccess,
    copyDestination: widget.isDeviceCopy ? null : _copyVault,
    exportFile: _saveFile,
  );

  Future<String?> _saveFile(String filename, Uint8List bytes) => FilePicker
      .platform
      .saveFile(dialogTitle: '選擇手冊匯出檔案的保存位置', fileName: filename, bytes: bytes);

  Future<void> _openDeviceCopy() async {
    if (!widget.valid() || !_controller.hasDeviceCopy) return;
    // Do not leave the original unlocked underneath another handbook.
    _controller.lock();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WidgetsRouteScope(
          changes: widget.access,
          isCurrent: widget.valid,
          child: _FamilyHandbookHost(
            userId: widget.userId,
            access: widget.access,
            valid: widget.valid,
            confirmAccess: widget.confirmAccess,
            onLockAccount: widget.onLockAccount,
            isDeviceCopy: true,
            online: widget.online,
          ),
        ),
      ),
    );
  }

  Future<void> _openRecovery({bool copy = false}) async {
    if (!widget.valid()) return;
    _controller.lock();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => WidgetsRouteScope(
          changes: widget.access,
          isCurrent: widget.valid,
          child: PageFamilyRecovery(
            controller: _recovery(copy),
            valid: widget.valid,
          ),
        ),
      ),
    );
    if (mounted && widget.valid() && !_controller.busy) {
      await _controller.load();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recovery = widget.online && ServiceFamilyRecoveryDevice.enabled;
    return PageFamilyHandbook(
      controller: _controller,
      accessChanges: widget.access,
      isAuthorized: widget.valid,
      onLockAccount: widget.onLockAccount,
      title: widget.isDeviceCopy ? 'Mina手冊（新手冊）' : familyHandbookTitle,
      deviceCopy: widget.isDeviceCopy,
      onOpenDeviceCopy: widget.isDeviceCopy ? null : _openDeviceCopy,
      onOpenRecovery: recovery ? _openRecovery : null,
      onOpenCopyRecovery: recovery && !widget.isDeviceCopy
          ? () => _openRecovery(copy: true)
          : null,
      prepareRecoveryBackup: recovery
          ? (key) => _controller.prepareRecoveryBackup(_recovery(false), key)
          : null,
      supportEmail: ServiceAccountSecurity.administratorEmail,
      contactSupport: () => ServiceAccountSecurity().contactAdministrator(
        subject: 'Life Pilot 使用協助',
        body: '您好，我需要使用協助。請告知可行的下一步，謝謝。',
      ),
    );
  }
}
