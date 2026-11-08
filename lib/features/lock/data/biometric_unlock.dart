import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/secure_store.dart';

/// Which biometric the device offers, for labels and icons.
enum BiometricKind {
  /// None available or enrolled.
  none,

  /// Face ID / face unlock.
  face,

  /// Touch ID / fingerprint.
  fingerprint,

  /// Something else (iris, or a type the platform doesn't name).
  other,
}

/// Texts for the system prompt (Android; iOS shows its own Face ID UI with
/// the `NSFaceIDUsageDescription` text).
class BiometricPromptTexts {
  /// Creates the texts.
  const BiometricPromptTexts({required this.title, required this.cancel});

  /// Prompt title.
  final String title;

  /// Label of the button that falls back to the PIN.
  final String cancel;
}

/// Result of a biometric unlock attempt.
sealed class BiometricResult {
  const BiometricResult();
}

/// The vault master key was released.
final class BiometricSuccess extends BiometricResult {
  /// Creates the result. The caller owns [masterKey].
  const BiometricSuccess(this.masterKey);

  /// The vault master key.
  final Uint8List masterKey;
}

/// The user cancelled or the face/finger wasn't recognised.
final class BiometricCancelled extends BiometricResult {
  /// Creates the result.
  const BiometricCancelled();
}

/// The stored key can't be used any more (biometrics changed on the device,
/// or it belongs to another vault). Biometric unlock has been turned off.
final class BiometricInvalidated extends BiometricResult {
  /// Creates the result.
  const BiometricInvalidated();
}

/// Unlocking the vault with Face ID / fingerprint.
abstract interface class BiometricUnlock {
  /// Which biometric is available and enrolled right now.
  Future<BiometricKind> availableKind();

  /// Whether biometric unlock is turned on for the vault [vaultId].
  Future<bool> isEnabled(String vaultId);

  /// Stores [masterKey] behind biometrics for [vaultId].
  Future<void> enable(String vaultId, Uint8List masterKey);

  /// Removes the biometric copy of the key. Safe to call when not enabled.
  Future<void> disable();

  /// Asks for Face ID / fingerprint and returns the master key of [vaultId].
  Future<BiometricResult> unlock(String vaultId, BiometricPromptTexts texts);
}

/// [BiometricUnlock] backed by the Keychain (iOS) and the Android Keystore.
///
/// The master key is stored a second time in an item that the operating
/// system itself only releases after a successful biometric check:
/// - iOS: `biometryCurrentSet`, so it becomes unreadable when a face or
///   finger is added or removed (no unlocking with a newly enrolled finger).
/// - Android: a Keystore key that requires strong biometrics for every
///   read and is invalidated by new enrolments.
/// Whether it's on is remembered in the normal secure store, so checking
/// doesn't trigger a prompt.
class PlatformBiometricUnlock implements BiometricUnlock {
  /// Creates the implementation. [store] is the normal (non-biometric)
  /// secure store, used for the on/off flag.
  PlatformBiometricUnlock(this._store, {LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final SecureStore _store;
  final LocalAuthentication _localAuth;

  static const String _kEnabledFor = 'biometric.enabledForVault';
  static const String _kKey = 'masterKey';

  static const IOSOptions _ios = IOSOptions(
    accountName: 'bluvault.biometric',
    accessibility: KeychainAccessibility.unlocked_this_device,
    accessControlFlags: [AccessControlFlag.biometryCurrentSet],
    synchronizable: false,
  );

  static AndroidOptions _android([BiometricPromptTexts? texts]) =>
      AndroidOptions.biometric(
        storageNamespace: 'bluvault_biometric',
        enforceBiometrics: true,
        requireBiometricsPerOperation: true,
        biometricType: AndroidBiometricType.strongBiometricOnly,
        biometricPromptTitle: texts?.title,
        biometricPromptNegativeButton: texts?.cancel,
      );

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  @override
  Future<BiometricKind> availableKind() async {
    try {
      if (!await _localAuth.isDeviceSupported()) return BiometricKind.none;
      final types = await _localAuth.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return BiometricKind.face;
      if (types.contains(BiometricType.fingerprint)) {
        return BiometricKind.fingerprint;
      }
      return types.isEmpty ? BiometricKind.none : BiometricKind.other;
    } on Object catch (e) {
      developer.log('Biometrics unavailable', name: 'lock', error: e);
      return BiometricKind.none;
    }
  }

  @override
  Future<bool> isEnabled(String vaultId) async =>
      await _store.read(_kEnabledFor) == vaultId;

  @override
  Future<void> enable(String vaultId, Uint8List masterKey) async {
    final value = jsonEncode({
      'vault': vaultId,
      'key': base64Encode(masterKey),
    });
    await _storage.write(
      key: _kKey,
      value: value,
      iOptions: _ios,
      aOptions: _android(),
    );
    await _store.write(_kEnabledFor, vaultId);
  }

  @override
  Future<void> disable() async {
    await _store.delete(_kEnabledFor);
    try {
      await _storage.delete(key: _kKey, iOptions: _ios, aOptions: _android());
    } on Object catch (e) {
      developer.log('Biometric key not deleted', name: 'lock', error: e);
    }
  }

  @override
  Future<BiometricResult> unlock(
    String vaultId,
    BiometricPromptTexts texts,
  ) async {
    String? value;
    try {
      value = await _storage.read(
        key: _kKey,
        iOptions: _ios,
        aOptions: _android(texts),
      );
    } on PlatformException catch (e) {
      developer.log('Biometric unlock failed: ${e.code}', name: 'lock');
      // Cancelled, not recognised or locked out by the system: the PIN is
      // the fallback. Only a missing item means the key is gone.
      return const BiometricCancelled();
    }
    if (value == null) {
      // iOS returns "not found" after the enrolled faces/fingers changed.
      await disable();
      return const BiometricInvalidated();
    }
    try {
      final json = jsonDecode(value) as Map<String, dynamic>;
      if (json['vault'] != vaultId) {
        await disable();
        return const BiometricInvalidated();
      }
      final key = base64Decode(json['key'] as String);
      if (key.length != CryptoService.keyLength) throw const FormatException();
      return BiometricSuccess(Uint8List.fromList(key));
    } on FormatException {
      await disable();
      return const BiometricInvalidated();
    }
  }
}
