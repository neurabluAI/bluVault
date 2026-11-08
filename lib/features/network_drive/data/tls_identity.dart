import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:basic_utils/basic_utils.dart';
import 'package:cryptography/cryptography.dart';

import '../../../utils/secure_store.dart';

/// The network drive's self-signed TLS certificate and private key.
class TlsIdentity {
  /// Creates an identity from PEM strings.
  const TlsIdentity({
    required this.certificatePem,
    required this.privateKeyPem,
    required this.fingerprint,
  });

  /// X.509 certificate (PEM).
  final String certificatePem;

  /// RSA private key (PEM). Secret.
  final String privateKeyPem;

  /// SHA-256 fingerprint of the certificate, as shown by Finder
  /// ("AB:12:…").
  final String fingerprint;

  /// A TLS context for `HttpServer.bindSecure`.
  SecurityContext toSecurityContext() => SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certificatePem))
    ..usePrivateKeyBytes(utf8.encode(privateKeyPem));

  /// Computes the SHA-256 fingerprint of a PEM certificate.
  static Future<String> fingerprintOf(String certificatePem) async {
    final body = certificatePem
        .replaceAll(RegExp(r'-----[A-Z ]+-----'), '')
        .replaceAll(RegExp(r'\s'), '');
    final hash = await Sha256().hash(base64Decode(body));
    return hash.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
  }
}

/// Creates the device's TLS identity once and keeps it in the secure store,
/// so the fingerprint stays the same and Finder can remember it.
class TlsIdentityStore {
  /// Creates the store.
  const TlsIdentityStore(this._store);

  final SecureStore _store;

  static const String _kCert = 'drive.tls.cert';
  static const String _kKey = 'drive.tls.key';

  /// Returns the stored identity, creating one on first use. Creating an
  /// RSA key takes a few seconds and runs in a background isolate.
  Future<TlsIdentity> loadOrCreate() async {
    var cert = await _store.read(_kCert);
    var key = await _store.read(_kKey);
    if (cert == null || key == null) {
      final created = await Isolate.run(generateSelfSigned);
      cert = created.cert;
      key = created.key;
      await _store.write(_kKey, key);
      await _store.write(_kCert, cert);
    }
    return TlsIdentity(
      certificatePem: cert,
      privateKeyPem: key,
      fingerprint: await TlsIdentity.fingerprintOf(cert),
    );
  }
}

/// Generates an RSA-2048 key and a self-signed certificate valid for 800
/// days (macOS accepts at most 825 for TLS server certificates).
({String cert, String key}) generateSelfSigned() {
  final pair = CryptoUtils.generateRSAKeyPair();
  final privateKey = pair.privateKey as RSAPrivateKey;
  final publicKey = pair.publicKey as RSAPublicKey;
  final csr = X509Utils.generateRsaCsrPem(
    {'CN': 'MobileVault', 'O': 'MobileVault'},
    privateKey,
    publicKey,
    san: ['mobilevault.local'],
  );
  final cert = X509Utils.generateSelfSignedCertificate(
    privateKey,
    csr,
    800,
    sans: ['mobilevault.local'],
    serialNumber: '${DateTime.now().millisecondsSinceEpoch}',
    // No keyUsage extension: basic_utils encodes its bit string with a set
    // padding bit, which BoringSSL (dart:io) rejects as invalid DER.
    extKeyUsage: [ExtendedKeyUsage.SERVER_AUTH],
  );
  return (cert: cert, key: CryptoUtils.encodeRSAPrivateKeyToPem(privateKey));
}
