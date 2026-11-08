import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/file_item.dart';
import 'package:mobilevault/features/vault/data/note.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/vault_storage.dart';

import '../../helpers/fakes.dart';

Stream<List<int>> streamOf(List<int> bytes, {int piece = 7}) async* {
  for (var i = 0; i < bytes.length; i += piece) {
    yield bytes.sublist(i, i + piece > bytes.length ? bytes.length : i + piece);
  }
}

Uint8List pattern(int length) =>
    Uint8List.fromList(List.generate(length, (i) => (i * 31 + 7) % 256));

void main() {
  final crypto = CryptoService();
  late VaultStorage storage;
  late VaultSession session;
  late VaultRepository repo;

  setUp(() async {
    storage = await tempStorage();
    session = VaultSession(crypto.newKey());
    repo = VaultRepository(
      session: session,
      storage: storage,
      crypto: crypto,
      chunkSize: 16,
    );
  });
  tearDown(deleteTempDirs);

  group('notes', () {
    test('create, load, update and delete', () async {
      final note = await repo.createNote(title: 'Bank', body: 'PIN 4711');
      expect((await repo.loadAll()).items, [note]);
      await repo.updateNote(note.copyWith(body: 'PIN 0815'));
      final loaded = (await repo.loadAll()).items.single as Note;
      expect(loaded.body, 'PIN 0815');
      await repo.delete(note.id);
      expect((await repo.loadAll()).items, isEmpty);
    });

    test('items are sorted newest first', () async {
      var t = DateTime.utc(2026, 1, 1);
      final clocked = VaultRepository(
        session: session,
        storage: storage,
        crypto: crypto,
        clock: () => t = t.add(const Duration(minutes: 1)),
      );
      final first = await clocked.createNote(title: 'a', body: '');
      final second = await clocked.createNote(title: 'b', body: '');
      expect((await clocked.loadAll()).items, [second, first]);
    });

    test('a note blob renamed to another id fails to decrypt', () async {
      final note = await repo.createNote(title: 'x', body: 'y');
      const otherId = '00000000-0000-4000-8000-000000000000';
      await storage.writeItem(otherId, (await storage.readItem(note.id))!);
      await storage.deleteItem(note.id);
      final result = await repo.loadAll();
      expect(result.items, isEmpty);
      expect(result.unreadable, 1);
    });
  });

  group('files', () {
    test('import round-trips content across many chunks', () async {
      final data = pattern(100); // 16-byte chunks -> 7 chunks
      final item = await repo.importStream(
        name: 'scan.pdf',
        content: streamOf(data),
      );
      expect(item.size, 100);
      expect(item.chunkCount, 7);
      expect(item.mimeType, 'application/pdf');
      expect(item.kind, FileKind.document);
      expect(await repo.readContent(item), data);
      expect((await repo.loadAll()).items.single, item);
    });

    test('exact multiple of the chunk size and empty files', () async {
      final exact = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(32)),
      );
      expect(exact.chunkCount, 2);
      expect(await repo.readContent(exact), pattern(32));

      final empty = await repo.importStream(
        name: 'empty.txt',
        content: const Stream.empty(),
      );
      expect(empty.size, 0);
      expect(await repo.readContent(empty), isEmpty);
    });

    test('images default to photos and keep their thumbnail', () async {
      final item = await repo.importStream(
        name: 'IMG_1.jpg',
        content: streamOf(pattern(20)),
        thumbnail: Uint8List.fromList([1, 2, 3]),
      );
      expect(item.kind, FileKind.photo);
      final loaded = (await repo.loadAll()).items.single as FileItem;
      expect(loaded.thumbnail, [1, 2, 3]);
    });

    test('range reads return exactly the requested bytes', () async {
      final data = pattern(100);
      final item = await repo.importStream(
        name: 'r.bin',
        content: streamOf(data),
      );
      Future<List<int>> range(int start, int end) async {
        final out = <int>[];
        await repo
            .openContent(item, start: start, end: end)
            .forEach(out.addAll);
        return out;
      }

      expect(await range(0, 100), data);
      expect(await range(5, 9), data.sublist(5, 9));
      expect(await range(15, 17), data.sublist(15, 17)); // spans 2 chunks
      expect(await range(90, 100), data.sublist(90));
      expect(await range(50, 50), isEmpty);
      expect(() => range(90, 101), throwsRangeError);
    });

    test('content and metadata on disk contain no plaintext', () async {
      final secret = utf8.encode('top secret contract ' * 5);
      await repo.importStream(
        name: 'secret-contract.txt',
        content: streamOf(secret),
      );
      for (final file in Directory(
        storage.root.path,
      ).listSync(recursive: true).whereType<File>()) {
        final text = latin1.decode(file.readAsBytesSync());
        expect(text, isNot(contains('secret')), reason: file.path);
      }
    });

    test('rename and move keep the content', () async {
      final data = pattern(40);
      final item = await repo.importStream(
        name: 'a.txt',
        content: streamOf(data),
      );
      final renamed = await repo.updateFile(
        item,
        name: 'b.txt',
        kind: FileKind.photo,
      );
      expect(renamed.name, 'b.txt');
      expect(renamed.kind, FileKind.photo);
      expect(await repo.readContent(renamed), data);
      final loaded = (await repo.loadAll()).items.single as FileItem;
      expect(loaded.name, 'b.txt');
    });

    test('delete removes metadata and chunks', () async {
      final item = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(40)),
      );
      await repo.delete(item.id);
      final left = Directory(storage.root.path)
          .listSync(recursive: true)
          .where((e) => e.path.contains(item.id));
      expect(left, isEmpty);
    });

    test('a tampered chunk fails to decrypt', () async {
      final item = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(40)),
      );
      final raw = (await storage.readChunk(item.id, 1))!;
      raw[20] ^= 0xff;
      await storage.writeChunk(item.id, 1, raw);
      expect(() => repo.readContent(item), throwsA(isA<CryptoFailure>()));
    });

    test('swapped chunks fail to decrypt', () async {
      final item = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(40)),
      );
      final c0 = (await storage.readChunk(item.id, 0))!;
      final c1 = (await storage.readChunk(item.id, 1))!;
      await storage.writeChunk(item.id, 0, c1);
      await storage.writeChunk(item.id, 1, c0);
      expect(() => repo.readContent(item), throwsA(isA<CryptoFailure>()));
    });

    test('a missing chunk is reported', () async {
      final item = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(40)),
      );
      File('${storage.root.path}/items/${item.id}.chunks/2').deleteSync();
      expect(
        () => repo.readContent(item),
        throwsA(isA<CorruptContentException>()),
      );
    });

    test('a failing import leaves nothing behind', () async {
      Stream<List<int>> broken() async* {
        yield pattern(40);
        throw const FileSystemException('read error');
      }

      await expectLater(
        repo.importStream(name: 'x.bin', content: broken()),
        throwsA(isA<FileSystemException>()),
      );
      final files = Directory('${storage.root.path}/items').listSync();
      expect(files, isEmpty);
    });

    test('cleanUp removes chunks of interrupted imports', () async {
      const orphan = '00000000-0000-4000-8000-000000000009';
      await storage.writeChunk(orphan, 0, Uint8List(30));
      final kept = await repo.importStream(
        name: 'k.bin',
        content: streamOf(pattern(20)),
      );
      await repo.cleanUp();
      expect(
        Directory('${storage.root.path}/items/$orphan.chunks').existsSync(),
        isFalse,
      );
      expect(await repo.readContent(kept), pattern(20));
    });

    test('a locked vault cannot read content', () async {
      final item = await repo.importStream(
        name: 'a.bin',
        content: streamOf(pattern(20)),
      );
      session.destroy();
      expect(
        () => repo.readContent(item),
        throwsA(isA<VaultLockedException>()),
      );
    });
  });
}
