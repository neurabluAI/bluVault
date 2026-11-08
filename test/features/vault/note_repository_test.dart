import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/note_repository.dart';
import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/vault_storage.dart';

import '../../helpers/fakes.dart';

void main() {
  final crypto = CryptoService();
  late VaultStorage storage;
  late VaultSession session;
  late NoteRepository repo;

  setUp(() async {
    storage = await tempStorage();
    session = VaultSession(crypto.newKey());
    repo = NoteRepository(session: session, storage: storage, crypto: crypto);
  });
  tearDown(deleteTempDirs);

  test('create, load, update and delete a note', () async {
    final note = await repo.create(title: 'Bank', body: 'PIN 4711');
    var loaded = await repo.loadAll();
    expect(loaded.notes, [note]);

    final updated = await repo.update(note.copyWith(body: 'PIN 0815'));
    loaded = await repo.loadAll();
    expect(loaded.notes.single.body, 'PIN 0815');
    expect(loaded.notes.single.updatedAt, updated.updatedAt);

    await repo.delete(note.id);
    expect((await repo.loadAll()).notes, isEmpty);
  });

  test('files on disk contain no plaintext and use UUID names', () async {
    await repo.create(title: 'Very secret title', body: 'very secret body');
    final files = Directory(storage.root.path)
        .listSync(recursive: true)
        .whereType<File>()
        .toList();
    for (final file in files) {
      final text = latin1.decode(file.readAsBytesSync());
      expect(text, isNot(contains('secret')), reason: file.path);
    }
    final blobs = files.where((f) => f.path.endsWith('.bin'));
    expect(
      blobs.single.uri.pathSegments.last,
      matches(RegExp(r'^[0-9a-f-]{36}\.bin$')),
    );
  });

  test('notes are sorted newest first', () async {
    var t = DateTime.utc(2026, 1, 1);
    final clocked = NoteRepository(
      session: session,
      storage: storage,
      crypto: crypto,
      clock: () => t = t.add(const Duration(minutes: 1)),
    );
    final first = await clocked.create(title: 'a', body: '');
    final second = await clocked.create(title: 'b', body: '');
    expect((await clocked.loadAll()).notes, [second, first]);
  });

  test('a different master key cannot read the notes', () async {
    await repo.create(title: 'x', body: 'y');
    final other = NoteRepository(
      session: VaultSession(crypto.newKey()),
      storage: storage,
      crypto: crypto,
    );
    final result = await other.loadAll();
    expect(result.notes, isEmpty);
    expect(result.unreadable, 1);
  });

  test('a blob renamed to another id fails to decrypt', () async {
    final note = await repo.create(title: 'x', body: 'y');
    const otherId = '00000000-0000-4000-8000-000000000000';
    final bytes = await storage.readItem(note.id);
    await storage.writeItem(otherId, bytes!);
    await storage.deleteItem(note.id);
    final result = await repo.loadAll();
    expect(result.notes, isEmpty);
    expect(result.unreadable, 1);
  });

  test('a corrupted blob is reported, others still load', () async {
    final good = await repo.create(title: 'good', body: '');
    const badId = '00000000-0000-4000-8000-000000000001';
    await storage.writeItem(badId, utf8.encode('not json'));
    final result = await repo.loadAll();
    expect(result.notes, [good]);
    expect(result.unreadable, 1);
  });

  test('operations fail after the vault locked', () async {
    session.destroy();
    expect(
      () => repo.create(title: 'x', body: 'y'),
      throwsA(isA<VaultLockedException>()),
    );
  });
}
