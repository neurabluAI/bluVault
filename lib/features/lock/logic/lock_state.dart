import 'package:equatable/equatable.dart';

import '../data/biometric_unlock.dart';
import '../data/vault_session.dart';

/// State of the vault lock.
sealed class VaultLockState extends Equatable {
  const VaultLockState();

  @override
  List<Object?> get props => [];
}

/// Checking whether a vault exists.
final class LockLoading extends VaultLockState {
  /// Creates the state.
  const LockLoading();
}

/// No vault yet: the user must choose a PIN.
final class LockSetupRequired extends VaultLockState {
  /// Creates the state. [wipedAfterFailures] is true when the previous vault
  /// was deleted because of too many wrong PINs.
  const LockSetupRequired({this.wipedAfterFailures = false});

  /// Whether the previous vault was deleted after too many wrong PINs.
  final bool wipedAfterFailures;

  @override
  List<Object?> get props => [wipedAfterFailures];
}

/// The vault exists but is locked.
final class LockLocked extends VaultLockState {
  /// Creates the state.
  const LockLocked({
    this.failedAttempts = 0,
    this.lockedUntil,
    this.verifying = false,
    this.lastAttemptFailed = false,
    this.attemptsBeforeWipe,
    this.biometricKind = BiometricKind.none,
    this.biometricInvalidated = false,
  });

  /// Consecutive wrong PINs.
  final int failedAttempts;

  /// No attempt is accepted before this time.
  final DateTime? lockedUntil;

  /// A PIN is being checked right now.
  final bool verifying;

  /// The most recent attempt was a wrong PIN.
  final bool lastAttemptFailed;

  /// Attempts left before the vault is deleted, or `null` if that setting
  /// is off.
  final int? attemptsBeforeWipe;

  /// Biometric that can unlock the vault, or [BiometricKind.none] when
  /// biometric unlock is off or unavailable.
  final BiometricKind biometricKind;

  /// Biometric unlock was just turned off because the device's faces or
  /// fingerprints changed.
  final bool biometricInvalidated;

  /// Returns a copy with the given fields replaced.
  LockLocked copyWith({bool? verifying}) => LockLocked(
    failedAttempts: failedAttempts,
    lockedUntil: lockedUntil,
    verifying: verifying ?? this.verifying,
    lastAttemptFailed: lastAttemptFailed,
    attemptsBeforeWipe: attemptsBeforeWipe,
    biometricKind: biometricKind,
    biometricInvalidated: biometricInvalidated,
  );

  @override
  List<Object?> get props => [
    failedAttempts,
    lockedUntil,
    verifying,
    lastAttemptFailed,
    attemptsBeforeWipe,
    biometricKind,
    biometricInvalidated,
  ];
}

/// The vault is open.
final class LockUnlocked extends VaultLockState {
  /// Creates the state for an open [session].
  const LockUnlocked(this.session);

  /// The session holding the master key.
  final VaultSession session;

  @override
  List<Object?> get props => [session];
}
