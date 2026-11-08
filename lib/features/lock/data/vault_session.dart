import 'dart:typed_data';

import '../../../utils/crypto_service.dart';

/// Thrown when an operation needs the vault key after the vault was locked.
class VaultLockedException implements Exception {
  /// Creates the exception.
  const VaultLockedException();

  @override
  String toString() => 'VaultLockedException: the vault is locked';
}

/// Holds the decrypted vault master key while the vault is unlocked.
///
/// There is exactly one session per unlock. [destroy] zeroes the key when
/// the vault locks; afterwards [useKey] throws [VaultLockedException].
class VaultSession {
  /// Creates a session that owns [masterKey].
  VaultSession(Uint8List masterKey) : _masterKey = masterKey;

  final Uint8List _masterKey;
  bool _active = true;

  /// Whether the session can still be used.
  bool get isActive => _active;

  /// Runs [action] with a private copy of the master key and wipes the copy
  /// afterwards.
  ///
  /// The copy means an operation that started before [destroy] still
  /// finishes with the correct key instead of a zeroed one.
  Future<T> useKey<T>(Future<T> Function(Uint8List key) action) async {
    if (!_active) throw const VaultLockedException();
    final copy = Uint8List.fromList(_masterKey);
    try {
      return await action(copy);
    } finally {
      CryptoService.wipe(copy);
    }
  }

  /// Zeroes the master key. The session can't be used afterwards.
  void destroy() {
    _active = false;
    CryptoService.wipe(_masterKey);
  }
}
