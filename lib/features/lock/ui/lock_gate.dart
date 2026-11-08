import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/vault_storage.dart';
import '../../../utils/secure_store.dart';
import '../../network_drive/data/tls_identity.dart';
import '../../network_drive/logic/network_drive_cubit.dart';
import '../../settings/logic/settings_cubit.dart';
import '../../vault/data/media_server.dart';
import '../../vault/data/vault_repository.dart';
import '../../vault/logic/vault_cubit.dart';
import '../logic/lock_cubit.dart';
import '../logic/lock_state.dart';
import 'setup_pin_screen.dart';
import 'unlock_screen.dart';
import 'widgets/auto_lock_scope.dart';
import 'widgets/privacy_cover.dart';
import 'widgets/screenshot_warning.dart';

/// Decides what the app shows based on the lock state.
///
/// [child] is the app's navigator with all vault screens. It is only in the
/// widget tree while the vault is unlocked: locking removes it completely,
/// together with every open screen, dialog and decrypted note.
class LockGate extends StatelessWidget {
  /// Creates the gate around the vault [child].
  const LockGate({super.key, required this.child});

  /// The vault navigator.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PrivacyCover(
      child: ScreenshotWarning(
        child: BlocConsumer<LockCubit, VaultLockState>(
          // Decoded photos and thumbnails live in Flutter's image cache;
          // drop them as soon as the vault locks.
          listenWhen: (a, b) => a is LockUnlocked && b is! LockUnlocked,
          listener: (context, state) => PaintingBinding.instance.imageCache
            ..clear()
            ..clearLiveImages(),
          builder: (context, state) => switch (state) {
            LockLoading() => const _LockedArea(
              pageKey: 'loading',
              child: Scaffold(body: Center(child: CircularProgressIndicator())),
            ),
            LockSetupRequired(:final wipedAfterFailures) => _LockedArea(
              pageKey: 'setup',
              child: SetupPinScreen(wipedAfterFailures: wipedAfterFailures),
            ),
            LockLocked() => const _LockedArea(
              pageKey: 'locked',
              child: UnlockScreen(),
            ),
            LockUnlocked(:final session) => MultiBlocProvider(
              // A new session gets fresh cubits with a fresh repository.
              // Locking disposes them, which also stops the network drive.
              key: ObjectKey(session),
              providers: [
                BlocProvider(
                  create: (context) => VaultCubit(
                    VaultRepository(
                      session: session,
                      storage: context.read<VaultStorage>(),
                      crypto: context.read<CryptoService>(),
                    ),
                  )..load(),
                ),
                BlocProvider(
                  create: (context) => NetworkDriveCubit(
                    vault: context.read<VaultCubit>(),
                    identities: TlsIdentityStore(context.read<SecureStore>()),
                  ),
                ),
              ],
              child: RepositoryProvider<MediaServer>(
                // Streams decrypted videos to the player on 127.0.0.1;
                // locking disposes it, which revokes every URL.
                create: (context) =>
                    MediaServer(context.read<VaultCubit>().repository),
                dispose: (server) => server.close(),
                child: BlocBuilder<SettingsCubit, SettingsState>(
                  builder: (context, settings) => AutoLockScope(
                    timeout: settings.autoLockTimeout,
                    onLock: context.read<LockCubit>().lock,
                    child: child,
                  ),
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// Hosts a screen shown outside the vault navigator, giving it its own
/// navigator so overlays, tooltips and dialogs work.
class _LockedArea extends StatelessWidget {
  const _LockedArea({required this.pageKey, required this.child});

  final String pageKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: ValueKey(pageKey),
      pages: [MaterialPage<void>(key: ValueKey(pageKey), child: child)],
      onDidRemovePage: (_) {},
    );
  }
}
