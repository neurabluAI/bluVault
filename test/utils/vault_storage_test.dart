import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  tearDown(deleteTempDirs);
  const id = '3f2b8c1e-4d5a-4b6c-8d7e-9f0a1b2c3d4e';

  test('writes, lists, reads and deletes items', () async {
    final storage = await tempStorage();
    await storage.writeItem(id, Uint8List.fromList([1, 2, 3]));
    expect(await storage.listItemIds(), [id]);
    expect(await storage.readItem(id), [1, 2, 3]);
    await storage.deleteItem(id);
    expect(await storage.listItemIds(), isEmpty);
    expect(await storage.readItem(id), isNull);
  });

  test('overwrites atomically and leaves no temp files', () async {
    final storage = await tempStorage();
    await storage.writeItem(id, Uint8List.fromList([1]));
    await storage.writeItem(id, Uint8List.fromList([2]));
    expect(await storage.readItem(id), [2]);
    final names = Directory('${storage.root.path}/items')
        .listSync()
        .map((e) => e.uri.pathSegments.last);
    expect(names, ['$id.bin']);
  });

  test('rejects ids that are not UUIDs (no path traversal)', () async {
    final storage = await tempStorage();
    expect(
      () => storage.writeItem('../escape', Uint8List(1)),
      throwsArgumentError,
    );
  });

  test('stores the vault id and wipe removes everything', () async {
    final storage = await tempStorage();
    await storage.writeVaultId('vault-1');
    await storage.writeItem(id, Uint8List.fromList([1]));
    expect(await storage.readVaultId(), 'vault-1');
    await storage.wipe();
    expect(await storage.readVaultId(), isNull);
    expect(await storage.listItemIds(), isEmpty);
  });
}
