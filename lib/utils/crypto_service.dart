import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:equatable/equatable.dart';

/// Thrown when decryption fails because the key is wrong or the data was
/// tampered with.
class CryptoFailure implements Exception {
  /// Creates a failure with a short [message].
  const CryptoFailure(this.message);

  /// Human-readable reason, for logs only. Never contains secrets.
  final String message;

  @override
  String toString() => 'CryptoFailure: $message';
}

/// Argon2id parameters used to turn a PIN into a key-encryption key.
class KdfParams extends Equatable {
  /// Creates Argon2id parameters.
  const KdfParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// Restores parameters stored with [toJson].
  factory KdfParams.fromJson(Map<String, dynamic> json) => KdfParams(
    memoryKiB: json['m'] as int,
    iterations: json['t'] as int,
    parallelism: json['p'] as int,
  );

  /// Default for new vaults (OWASP minimum recommendation for Argon2id).
  static const KdfParams standard = KdfParams(
    memoryKiB: 19456,
    iterations: 2,
    parallelism: 1,
  );

  /// Memory cost in KiB.
  final int memoryKiB;

  /// Number of passes.
  final int iterations;

  /// Degree of parallelism.
  final int parallelism;

  /// Serialises the parameters so they can be stored next to the salt.
  Map<String, dynamic> toJson() => {
    'm': memoryKiB,
    't': iterations,
    'p': parallelism,
  };

  @override
  List<Object?> get props => [memoryKiB, iterations, parallelism];
}

/// An AES-GCM encrypted value: nonce, ciphertext and authentication tag.
class SealedBox extends Equatable {
  /// Creates a sealed box from its parts.
  const SealedBox({
    required this.nonce,
    required this.cipherText,
    required this.mac,
  });

  /// Restores a box serialised with [toJson].
  factory SealedBox.fromJson(Map<String, dynamic> json) => SealedBox(
    nonce: base64Decode(json['n'] as String),
    cipherText: base64Decode(json['c'] as String),
    mac: base64Decode(json['m'] as String),
  );

  /// 12-byte random nonce.
  final Uint8List nonce;

  /// Encrypted bytes.
  final Uint8List cipherText;

  /// 16-byte GCM authentication tag.
  final Uint8List mac;

  /// Serialises the box as base64 strings.
  Map<String, String> toJson() => {
    'n': base64Encode(nonce),
    'c': base64Encode(cipherText),
    'm': base64Encode(mac),
  };

  @override
  List<Object?> get props => [nonce, cipherText, mac];
}

/// All cryptographic operations of the app: AES-256-GCM for data and
/// key wrapping, Argon2id for deriving a key from the PIN.
class CryptoService {
  /// Creates the service. [random] can be injected for tests.
  CryptoService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  final AesGcm _aes = AesGcm.with256bits();

  /// Length of all symmetric keys in bytes.
  static const int keyLength = 32;

  /// Returns [length] cryptographically secure random bytes.
  Uint8List randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  /// Creates a new random 256-bit key.
  Uint8List newKey() => randomBytes(keyLength);

  /// Encrypts [plainText] with [key]. [aad] is authenticated but not
  /// encrypted, and must be passed again to [open].
  Future<SealedBox> seal(
    Uint8List key,
    List<int> plainText, {
    List<int> aad = const [],
  }) async {
    final box = await _aes.encrypt(
      plainText,
      secretKey: SecretKey(key),
      nonce: randomBytes(_aes.nonceLength),
      aad: aad,
    );
    return SealedBox(
      nonce: Uint8List.fromList(box.nonce),
      cipherText: Uint8List.fromList(box.cipherText),
      mac: Uint8List.fromList(box.mac.bytes),
    );
  }

  /// Decrypts [box] with [key]. Throws [CryptoFailure] if the key or [aad]
  /// is wrong or the data was modified.
  Future<Uint8List> open(
    Uint8List key,
    SealedBox box, {
    List<int> aad = const [],
  }) async {
    try {
      final clear = await _aes.decrypt(
        SecretBox(box.cipherText, nonce: box.nonce, mac: Mac(box.mac)),
        secretKey: SecretKey(key),
        aad: aad,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const CryptoFailure('authentication failed');
    }
  }

  /// Derives a key-encryption key from [pin] and [salt] with Argon2id.
  ///
  /// Runs in a background isolate because it is deliberately slow.
  Future<Uint8List> deriveKeyFromPin(
    String pin,
    Uint8List salt,
    KdfParams params,
  ) {
    return Isolate.run(() async {
      final argon = Argon2id(
        parallelism: params.parallelism,
        memory: params.memoryKiB,
        iterations: params.iterations,
        hashLength: keyLength,
      );
      final key = await argon.deriveKeyFromPassword(password: pin, nonce: salt);
      return Uint8List.fromList(await key.extractBytes());
    });
  }

  /// Overwrites [bytes] with zeros. Dart cannot guarantee that no other copy
  /// exists in memory, but this removes the copy we control.
  static void wipe(Uint8List bytes) => bytes.fillRange(0, bytes.length, 0);
}
