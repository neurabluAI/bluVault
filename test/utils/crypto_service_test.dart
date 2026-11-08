import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../helpers/fakes.dart';

void main() {
  final crypto = CryptoService();

  group('seal / open', () {
    test('round-trips data', () async {
      final key = crypto.newKey();
      final box = await crypto.seal(key, utf8.encode('secret note'));
      expect(utf8.decode(await crypto.open(key, box)), 'secret note');
    });

    test('ciphertext does not contain the plaintext', () async {
      final key = crypto.newKey();
      final box = await crypto.seal(key, utf8.encode('secret note'));
      expect(
        utf8.decode(box.cipherText, allowMalformed: true),
        isNot(contains('secret')),
      );
    });

    test('uses a fresh nonce every time', () async {
      final key = crypto.newKey();
      final a = await crypto.seal(key, [1, 2, 3]);
      final b = await crypto.seal(key, [1, 2, 3]);
      expect(a.nonce, isNot(equals(b.nonce)));
      expect(a.cipherText, isNot(equals(b.cipherText)));
    });

    test('wrong key fails', () async {
      final box = await crypto.seal(crypto.newKey(), [1, 2, 3]);
      expect(
        () => crypto.open(crypto.newKey(), box),
        throwsA(isA<CryptoFailure>()),
      );
    });

    test('tampered ciphertext fails', () async {
      final key = crypto.newKey();
      final box = await crypto.seal(key, [1, 2, 3, 4]);
      final tampered = SealedBox(
        nonce: box.nonce,
        cipherText: Uint8List.fromList(box.cipherText)..[0] ^= 0xff,
        mac: box.mac,
      );
      expect(() => crypto.open(key, tampered), throwsA(isA<CryptoFailure>()));
    });

    test('wrong associated data fails', () async {
      final key = crypto.newKey();
      final box = await crypto.seal(key, [1], aad: utf8.encode('item-a'));
      expect(
        () => crypto.open(key, box, aad: utf8.encode('item-b')),
        throwsA(isA<CryptoFailure>()),
      );
    });

    test('box survives JSON serialisation', () async {
      final key = crypto.newKey();
      final box = await crypto.seal(key, [9, 8, 7]);
      final restored = SealedBox.fromJson(
        jsonDecode(jsonEncode(box.toJson())) as Map<String, dynamic>,
      );
      expect(await crypto.open(key, restored), [9, 8, 7]);
    });
  });

  group('deriveKeyFromPin', () {
    test('same PIN and salt give the same key', () async {
      final salt = crypto.randomBytes(16);
      final a = await crypto.deriveKeyFromPin('482915', salt, fastKdf);
      final b = await crypto.deriveKeyFromPin('482915', salt, fastKdf);
      expect(a, equals(b));
      expect(a.length, CryptoService.keyLength);
    });

    test('different PIN or salt gives a different key', () async {
      final salt = crypto.randomBytes(16);
      final a = await crypto.deriveKeyFromPin('482915', salt, fastKdf);
      final b = await crypto.deriveKeyFromPin('482916', salt, fastKdf);
      final c = await crypto.deriveKeyFromPin(
        '482915',
        crypto.randomBytes(16),
        fastKdf,
      );
      expect(a, isNot(equals(b)));
      expect(a, isNot(equals(c)));
    });
  });

  test('wipe zeroes the bytes', () {
    final key = crypto.newKey();
    CryptoService.wipe(key);
    expect(key.every((b) => b == 0), isTrue);
  });
}
