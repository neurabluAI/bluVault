import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';

void main() {
  test('useKey gives a copy of the key and wipes the copy', () async {
    final session = VaultSession(Uint8List.fromList([1, 2, 3]));
    late Uint8List seen;
    await session.useKey((key) async {
      expect(key, [1, 2, 3]);
      seen = key;
    });
    expect(seen, [0, 0, 0]);
  });

  test('destroy zeroes the key and blocks further use', () async {
    final key = Uint8List.fromList([1, 2, 3]);
    final session = VaultSession(key)..destroy();
    expect(key, [0, 0, 0]);
    expect(session.isActive, isFalse);
    expect(
      () => session.useKey((_) async {}),
      throwsA(isA<VaultLockedException>()),
    );
  });

  test('an operation started before destroy still sees the real key', () async {
    final session = VaultSession(Uint8List.fromList([7, 7]));
    final result = session.useKey((key) async {
      await Future<void>.delayed(Duration.zero);
      return List<int>.of(key);
    });
    session.destroy();
    expect(await result, [7, 7]);
  });
}
