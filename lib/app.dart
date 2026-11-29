import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'design/bv_theme.dart';
import 'features/lock/data/biometric_unlock.dart';
import 'features/lock/data/key_repository.dart';
import 'features/lock/logic/lock_cubit.dart';
import 'features/lock/ui/lock_gate.dart';
import 'features/settings/data/settings_repository.dart';
import 'features/settings/logic/settings_cubit.dart';
import 'features/vault/data/picker_service.dart';
import 'features/vault/ui/vault_home_screen.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_resolution.dart';
import 'utils/crypto_service.dart';
import 'utils/secure_store.dart';
import 'utils/vault_storage.dart';

/// Root widget. Dependencies are passed in so tests can swap them.
class BluVaultApp extends StatelessWidget {
  /// Creates the app.
  const BluVaultApp({
    super.key,
    required this.store,
    required this.storage,
    required this.crypto,
    this.kdfParams = KdfParams.standard,
    this.picker,
    this.biometrics,
  });

  /// Keychain / Keystore access.
  final SecureStore store;

  /// Encrypted blob storage.
  final VaultStorage storage;

  /// Cryptography.
  final CryptoService crypto;

  /// Argon2id parameters for new vaults.
  final KdfParams kdfParams;

  /// Camera / photo / file pickers; the platform ones when `null`.
  final PickerService? picker;

  /// Face ID / fingerprint unlock; the platform one when `null`.
  final BiometricUnlock? biometrics;

  @override
  Widget build(BuildContext context) {
    final settingsRepository = SettingsRepository(store);
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: storage),
        RepositoryProvider.value(value: crypto),
        RepositoryProvider<SecureStore>.value(value: store),
        RepositoryProvider.value(value: settingsRepository),
        RepositoryProvider<PickerService>(
          create: (_) => picker ?? PlatformPickerService(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => LockCubit(
              keys: KeyRepository(
                store: store,
                crypto: crypto,
                kdfParams: kdfParams,
              ),
              storage: storage,
              settings: settingsRepository,
              biometrics: biometrics ?? PlatformBiometricUnlock(store),
            )..init(),
          ),
          BlocProvider(
            create: (_) => SettingsCubit(settingsRepository)..load(),
          ),
        ],
        child: MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // English is the default and the fallback for unsupported
          // languages (Flutter would otherwise pick German, the first
          // supported locale alphabetically).
          localeListResolutionCallback: (preferred, supported) =>
              resolveAppLocale(preferred, supported),
          theme: BvTheme.light(),
          darkTheme: BvTheme.dark(),
          home: const VaultHomeScreen(),
          // The navigator (`child`) only exists while the vault is unlocked.
          builder: (context, child) => LockGate(child: child!),
        ),
      ),
    );
  }
}
