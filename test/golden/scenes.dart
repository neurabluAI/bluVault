// Fixed-state screens for golden tests and visual review.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:io';

import 'package:bluvault/design/bv_theme.dart';
import 'package:bluvault/features/lock/data/biometric_unlock.dart';
import 'package:bluvault/features/lock/data/key_repository.dart';
import 'package:bluvault/features/lock/data/vault_session.dart';
import 'package:bluvault/features/lock/logic/lock_cubit.dart';
import 'package:bluvault/features/lock/logic/lock_state.dart';
import 'package:bluvault/features/lock/ui/setup_pin_screen.dart';
import 'package:bluvault/features/lock/ui/unlock_screen.dart';
import 'package:bluvault/features/lock/ui/widgets/privacy_cover.dart';
import 'package:bluvault/features/network_drive/data/drive_credentials.dart';
import 'package:bluvault/features/network_drive/data/tls_identity.dart';
import 'package:bluvault/features/network_drive/logic/network_drive_cubit.dart';
import 'package:bluvault/features/network_drive/ui/network_drive_screen.dart';
import 'package:bluvault/features/network_drive/webdav/webdav_server.dart';
import 'package:bluvault/features/settings/data/settings_repository.dart';
import 'package:bluvault/features/settings/logic/settings_cubit.dart';
import 'package:bluvault/features/settings/ui/settings_screen.dart';
import 'package:bluvault/features/vault/data/file_item.dart';
import 'package:bluvault/features/vault/data/folder_item.dart';
import 'package:bluvault/features/vault/data/note.dart';
import 'package:bluvault/features/vault/data/vault_item.dart';
import 'package:bluvault/features/vault/data/vault_repository.dart';
import 'package:bluvault/features/vault/logic/vault_cubit.dart';
import 'package:bluvault/features/vault/ui/file_viewer_screen.dart';
import 'package:bluvault/features/vault/ui/note_editor_screen.dart';
import 'package:bluvault/features/vault/ui/vault_home_screen.dart';
import 'package:bluvault/l10n/generated/app_localizations.dart';
import 'package:bluvault/utils/crypto_service.dart';
import 'package:bluvault/utils/vault_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../helpers/fakes.dart';

/// Screen size of the 6.9" iPhone in logical pixels.
const Size phoneSize = Size(440, 956);

final DateTime _t = DateTime.utc(2026, 11, 28, 9, 41);

class _FixedLockCubit extends LockCubit {
  _FixedLockCubit(VaultLockState state)
    : super(
        keys: KeyRepository(
          store: InMemorySecureStore(),
          crypto: CryptoService(),
        ),
        storage: VaultStorage(Directory.systemTemp),
        settings: SettingsRepository(InMemorySecureStore()),
      ) {
    emit(state);
  }
}

class _FixedVaultCubit extends VaultCubit {
  _FixedVaultCubit(VaultState state)
    : super(
        VaultRepository(
          session: VaultSession(CryptoService().newKey()),
          storage: VaultStorage(Directory.systemTemp),
          crypto: CryptoService(),
        ),
      ) {
    emit(state);
  }
}

class _FixedSettingsCubit extends SettingsCubit {
  _FixedSettingsCubit() : super(SettingsRepository(InMemorySecureStore())) {
    emit(const SettingsState(wipeOnFailures: true));
  }
}

class _FixedDriveCubit extends NetworkDriveCubit {
  _FixedDriveCubit(NetworkDriveState state, VaultCubit vault)
    : super(vault: vault, identities: TlsIdentityStore(InMemorySecureStore())) {
    emit(state);
  }
}

/// Sample vault content.
VaultState sampleVault({bool empty = false}) {
  if (empty) return const VaultState(status: VaultStatus.ready);
  FileItem file(String id, String name, String mime, int size, FileKind kind) =>
      FileItem(
        id: id,
        name: name,
        mimeType: mime,
        size: size,
        kind: kind,
        chunkSize: 262144,
        chunkCount: 1,
        createdAt: _t,
        updatedAt: _t,
      );
  return VaultState(
    status: VaultStatus.ready,
    items: [
      FolderItem(
        id: 'f1',
        name: 'Taxes',
        section: VaultSection.notes,
        createdAt: _t,
        updatedAt: _t,
      ),
      FolderItem(
        id: 'f2',
        name: 'Travel',
        section: VaultSection.notes,
        createdAt: _t,
        updatedAt: _t,
      ),
      Note(
        id: 'n1',
        title: 'Bank & insurance',
        body: 'IBAN DE00 1234 5678 9000 · policy no. 4711',
        folderId: 'f1',
        createdAt: _t,
        updatedAt: _t,
      ),
      Note(
        id: 'n2',
        title: 'Wi-Fi at the cabin',
        body: 'Network "Huette", password on the router',
        createdAt: _t,
        updatedAt: _t,
      ),
      Note(
        id: 'n3',
        title: '',
        body: 'Ideas for the birthday surprise',
        createdAt: _t,
        updatedAt: _t,
      ),
      Note(
        id: 'n4',
        title: 'Doctor appointments',
        body: 'Dr. Weber, Tue 10:30 – bring the referral',
        createdAt: _t,
        updatedAt: _t,
      ),
      file('p1', 'IMG_0001.jpg', 'image/jpeg', 3877837, FileKind.photo),
      file('p2', 'IMG_0006.jpg', 'image/jpeg', 2713498, FileKind.photo),
      file('p3', 'Clip.mov', 'video/quicktime', 18000000, FileKind.photo),
      file(
        'd1',
        'Rental contract.pdf',
        'application/pdf',
        2400000,
        FileKind.document,
      ),
      file('d2', 'Passport scan.png', 'image/png', 1300000, FileKind.document),
      file('d3', 'Recovery codes.txt', 'text/plain', 1200, FileKind.document),
      file('d4', 'Backup.zip', 'application/zip', 48000000, FileKind.document),
    ],
  );
}

/// One renderable scene.
class Scene {
  /// Creates a scene.
  const Scene(this.name, this.build);

  /// File-name friendly name.
  final String name;

  /// Builds the screen below the providers.
  final Widget Function() build;
}

/// The scenes for golden tests.
final List<Scene> goldenScenes = [
  Scene(
    'lock',
    () => _withProviders(
      lock: const LockLocked(
        failedAttempts: 1,
        lastAttemptFailed: true,
        biometricKind: BiometricKind.face,
      ),
      child: const UnlockScreen(),
    ),
  ),
  Scene('home', () => _withProviders(child: const VaultHomeScreen())),
  Scene('settings', () => _withProviders(child: const SettingsScreen())),
  Scene(
    'sharing',
    () => _withProviders(drive: _sharing(), child: const NetworkDriveScreen()),
  ),
];

/// Scenes checked at iPad size.
final List<Scene> ipadScenes = [
  Scene('home', () => _withProviders(child: const VaultHomeScreen())),
  Scene(
    'photos',
    () => _withProviders(
      child: const VaultHomeScreen(initialSection: VaultSection.photos),
    ),
  ),
  Scene('settings', () => _withProviders(child: const SettingsScreen())),
  Scene(
    'sharing',
    () => _withProviders(drive: _sharing(), child: const NetworkDriveScreen()),
  ),
];

/// iPad Pro 13" in portrait and landscape (logical pixels).
const Size ipadPortrait = Size(1032, 1376);

/// iPad Pro 13" landscape.
const Size ipadLandscape = Size(1376, 1032);

/// Additional scenes for visual review only.
final List<Scene> reviewScenes = [
  ...goldenScenes,
  Scene(
    'setup_wiped',
    () => _withProviders(
      lock: const LockSetupRequired(wipedAfterFailures: true),
      child: const SetupPinScreen(wipedAfterFailures: true),
    ),
  ),
  Scene(
    'home_empty',
    () => _withProviders(
      vault: sampleVault(empty: true),
      child: const VaultHomeScreen(),
    ),
  ),
  Scene(
    'drive_off',
    () => _withProviders(
      drive: const DriveOff(reason: DriveStopReason.noWifi),
      child: const NetworkDriveScreen(),
    ),
  ),
  Scene(
    'note_editor',
    () => _withProviders(
      child: NoteEditorScreen(
        note: sampleVault().items.whereType<Note>().first,
      ),
    ),
  ),
  Scene(
    'file_no_preview',
    () => _withProviders(child: const FileViewerScreen(itemId: 'd4')),
  ),
  Scene('privacy_cover', () => const PrivacyCoverView()),
];

DriveSharing _sharing() => DriveSharing(
  url: 'https://192.168.1.23:8443',
  credentials: const DriveCredentials(
    username: 'vault',
    password: 'k7m2-p9qx-4tdw',
  ),
  fingerprint: List.generate(
    32,
    (i) =>
        ((i * 37 + 11) % 256).toRadixString(16).padLeft(2, '0').toUpperCase(),
  ).join(':'),
  readOnly: true,
  excluded: const {},
  clients: [DriveClient(address: '192.168.1.42', lastSeen: _t)],
  blocked: const [
    BlockedClient(address: '192.168.1.77', guessedPasswords: true),
  ],
  log: [
    AccessLogEntry(
      time: _t,
      client: '192.168.1.42',
      method: 'GET',
      path: '/Files/Rental contract.pdf',
      status: 200,
    ),
    AccessLogEntry(
      time: _t,
      client: '192.168.1.77',
      method: 'PROPFIND',
      path: '/',
      status: 401,
    ),
  ],
);

Widget _withProviders({
  VaultLockState lock = const LockLocked(),
  VaultState? vault,
  NetworkDriveState drive = const DriveOff(),
  required Widget child,
}) {
  final vaultCubit = _FixedVaultCubit(vault ?? sampleVault());
  return MultiRepositoryProvider(
    providers: [
      RepositoryProvider.value(
        value: SettingsRepository(InMemorySecureStore()),
      ),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider<LockCubit>(create: (_) => _FixedLockCubit(lock)),
        BlocProvider<SettingsCubit>(create: (_) => _FixedSettingsCubit()),
        BlocProvider<VaultCubit>.value(value: vaultCubit),
        BlocProvider<NetworkDriveCubit>(
          create: (_) => _FixedDriveCubit(drive, vaultCubit),
        ),
      ],
      child: child,
    ),
  );
}

/// Wraps [scene] in a themed, localised app.
Widget sceneApp(Scene scene, {required bool dark, required Locale locale}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: BvTheme.light(),
      darkTheme: BvTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: scene.build(),
    );
