import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../utils/vault_storage.dart';
import '../../settings/data/settings_repository.dart';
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
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const LockLoading());

  final KeyRepository _keys;
  final VaultStorage _storage;
  final SettingsRepository _settings;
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
  }

  bool _isLockedOut(LockoutRecord record) {
    final until = record.lockedUntil;
    return until != null && _clock().toUtc().isBefore(until);
  }

  Future<LockLocked> _lockedState({bool lastAttemptFailed = false}) async {
    final record = await _keys.readLockout();
    final wipeEnabled = await _settings.wipeOnFailures();
    return LockLocked(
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
