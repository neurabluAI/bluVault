import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/vault_storage.dart';
import '../../settings/data/settings_repository.dart';
import '../data/biometric_unlock.dart';
import '../data/key_repository.dart';
import '../data/vault_session.dart';
import 'lock_state.dart';
import 'lockout_policy.dart';
import 'pin_rules.dart';

/// Controls vault setup, unlocking, locking and wiping.
class LockCubit extends Cubit<VaultLockState> {
  /// Creates the cubit. [clock] can be injected for tests.
  LockCubit({
    required this._keys,
    required this._storage,
    required this._settings,
    this._biometrics,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const LockLoading());

  final KeyRepository _keys;
  final VaultStorage _storage;
  final SettingsRepository _settings;
  final BiometricUnlock? _biometrics;
  final DateTime Function() _clock;

  /// Decides whether to show setup or the lock screen.
  ///
  /// Keychain items survive an app reinstall on iOS while the files don't.
  /// If they don't belong together, the leftover keys are deleted.
  Future<void> init() async {
    final keyVaultId = await _keys.vaultId();
    final fileVaultId = await _storage.readVaultId();
    if (keyVaultId == null ||
        keyVaultId != fileVaultId ||
        !await _keys.hasVault()) {
      await _keys.wipe();
      await _storage.wipe();
      await _biometrics?.disable();
      emit(const LockSetupRequired());
      return;
    }
    emit(await _lockedState());
  }

  /// Creates a new vault protected by [pin] and opens it.
  ///
  /// Throws [ArgumentError] if [pin] breaks [PinRules].
  Future<void> setUp(String pin) async {
    if (PinRules.isTooSimple(pin)) {
      throw ArgumentError.value('***', 'pin', 'too simple');
    }
    await _storage.wipe();
    final created = await _keys.createVault(pin);
    await _storage.writeVaultId(created.vaultId);
    await _keys.writeLockout(const LockoutRecord(failedAttempts: 0));
    emit(LockUnlocked(VaultSession(created.masterKey)));
  }

  /// Tries to open the vault with [pin].
  Future<void> unlock(String pin) async {
    final current = state;
    if (current is! LockLocked || current.verifying) return;
    final record = await _keys.readLockout();
    if (_isLockedOut(record)) {
      emit(await _lockedState());
      return;
    }
    emit(current.copyWith(verifying: true));
    try {
      await _verify(pin, record);
    } on Object catch (e, stack) {
      developer.log('Unlock failed', name: 'lock', error: e, stackTrace: stack);
      emit(await _lockedState());
    }
  }

  Future<void> _verify(String pin, LockoutRecord record) async {
    // Count the attempt before checking it, so killing the app during the
    // slow check doesn't give a free guess.
    final failed = record.failedAttempts + 1;
    await _keys.writeLockout(
      LockoutRecord(failedAttempts: failed, lockedUntil: record.lockedUntil),
    );

    final masterKey = await _keys.unlock(pin);
    if (masterKey != null) {
      await _keys.writeLockout(const LockoutRecord(failedAttempts: 0));
      await _keys.ensureKeyCheck(masterKey);
      emit(LockUnlocked(VaultSession(masterKey)));
      return;
    }

    if (await _settings.wipeOnFailures() &&
        failed >= LockoutPolicy.wipeAfterAttempts) {
      await _wipeAll();
      emit(const LockSetupRequired(wipedAfterFailures: true));
      return;
    }

    final delay = LockoutPolicy.delayAfter(failed);
    await _keys.writeLockout(
      LockoutRecord(
        failedAttempts: failed,
        lockedUntil: delay == null ? null : _clock().toUtc().add(delay),
      ),
    );
    emit(await _lockedState(lastAttemptFailed: true));
  }

  /// Opens the vault with Face ID / fingerprint. Cancelling keeps the
  /// vault locked without counting as a wrong attempt.
  Future<void> unlockWithBiometrics(BiometricPromptTexts texts) async {
    final current = state;
    final biometrics = _biometrics;
    if (current is! LockLocked || current.verifying || biometrics == null) {
      return;
    }
    if (current.biometricKind == BiometricKind.none) return;
    final vaultId = await _keys.vaultId();
    if (vaultId == null) return;
    emit(current.copyWith(verifying: true));
    try {
      switch (await biometrics.unlock(vaultId, texts)) {
        case BiometricSuccess(:final masterKey):
          if (!await _keys.isMasterKey(masterKey)) {
            CryptoService.wipe(masterKey);
            await biometrics.disable();
            emit(await _lockedState(biometricInvalidated: true));
            return;
          }
          await _keys.writeLockout(const LockoutRecord(failedAttempts: 0));
          emit(LockUnlocked(VaultSession(masterKey)));
        case BiometricCancelled():
          emit(await _lockedState());
        case BiometricInvalidated():
          emit(await _lockedState(biometricInvalidated: true));
      }
    } on Object catch (e, stack) {
      developer.log(
        'Biometric unlock failed',
        name: 'lock',
        error: e,
        stackTrace: stack,
      );
      emit(await _lockedState());
    }
  }

  /// Which biometric the device offers and whether it unlocks this vault.
  Future<({BiometricKind kind, bool enabled})> biometricStatus() async {
    final biometrics = _biometrics;
    final vaultId = await _keys.vaultId();
    if (biometrics == null || vaultId == null) {
      return (kind: BiometricKind.none, enabled: false);
    }
    return (
      kind: await biometrics.availableKind(),
      enabled: await biometrics.isEnabled(vaultId),
    );
  }

  /// Turns biometric unlock on or off. Only possible while the vault is
  /// unlocked, because turning it on stores the master key.
  Future<bool> setBiometricsEnabled({required bool enabled}) async {
    final current = state;
    final biometrics = _biometrics;
    if (current is! LockUnlocked || biometrics == null) return false;
    if (!enabled) {
      await biometrics.disable();
      return true;
    }
    final vaultId = await _keys.vaultId();
    if (vaultId == null) return false;
    if (await biometrics.availableKind() == BiometricKind.none) return false;
    await current.session.useKey((key) async {
      await _keys.ensureKeyCheck(key);
      await biometrics.enable(vaultId, key);
    });
    return true;
  }

  /// Locks the vault and zeroes the master key.
  Future<void> lock() async {
    final current = state;
    if (current is! LockUnlocked) return;
    current.session.destroy();
    emit(await _lockedState());
  }

  /// Deletes the vault, all keys and all settings.
  Future<void> wipe() async {
    await _wipeAll();
    emit(const LockSetupRequired());
  }

  Future<void> _wipeAll() async {
    final current = state;
    if (current is LockUnlocked) current.session.destroy();
    await _storage.wipe();
    await _keys.wipe();
    await _biometrics?.disable();
  }

  bool _isLockedOut(LockoutRecord record) {
    final until = record.lockedUntil;
    return until != null && _clock().toUtc().isBefore(until);
  }

  Future<LockLocked> _lockedState({
    bool lastAttemptFailed = false,
    bool biometricInvalidated = false,
  }) async {
    final record = await _keys.readLockout();
    final wipeEnabled = await _settings.wipeOnFailures();
    final biometric = biometricInvalidated
        ? (kind: BiometricKind.none, enabled: false)
        : await biometricStatus();
    return LockLocked(
      biometricKind: biometric.enabled ? biometric.kind : BiometricKind.none,
      biometricInvalidated: biometricInvalidated,
      failedAttempts: record.failedAttempts,
      lockedUntil: _isLockedOut(record) ? record.lockedUntil : null,
      lastAttemptFailed: lastAttemptFailed,
      attemptsBeforeWipe: wipeEnabled
          ? LockoutPolicy.wipeAfterAttempts - record.failedAttempts
          : null,
    );
  }

  @override
  Future<void> close() {
    final current = state;
    if (current is LockUnlocked) current.session.destroy();
    return super.close();
  }
}
