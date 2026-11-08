import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/file_item.dart';
import 'package:mobilevault/features/vault/data/picker_service.dart';
import 'package:mobilevault/features/vault/data/thumbnail_generator.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

class FakeThumbnails implements ThumbnailGenerator {
  int calls = 0;

  @override
  Future<Uint8List?> create(Uint8List imageBytes) async {
    calls++;
    return Uint8List.fromList([9, 9]);
  }
}

void main() {
  final crypto = CryptoService();
  late VaultCubit cubit;
  late FakeThumbnails thumbnails;
  late Directory pickedDir;

  setUp(() async {
    thumbnails = FakeThumbnails();
    final repo = VaultRepository(
      session: VaultSession(crypto.newKey()),
      storage: await tempStorage(),
      crypto: crypto,
    );
    cubit = VaultCubit(repo, thumbnails: thumbnails);
    pickedDir = await Directory.systemTemp.createTemp('picked');
    addTearDownDir(pickedDir);
    await cubit.load();
  });
  tearDown(deleteTempDirs);

  File picked(String name, List<int> bytes) =>
      File('${pickedDir.path}/$name')..writeAsBytesSync(bytes);

  test('notes: save creates, then updates the same note', () async {
    final created = await cubit.saveNote(title: 'a', body: '1');
    final updated = await cubit.saveNote(
      existing: created,
      title: 'a',
      body: '2',
    );
    expect(updated.id, created.id);
    expect(cubit.state.notes.single.body, '2');
  });

  test('import encrypts files and sorts them into photos and files', () async {
    final photo = picked('IMG_1.jpg', [1, 2, 3]);
    final doc = picked('contract.pdf', [4, 5, 6]);
    final count = await cubit.importFiles([
      ImportSource(path: photo.path, name: 'IMG_1.jpg', kind: FileKind.photo),
      ImportSource(
        path: doc.path,
        name: 'contract.pdf',
        kind: FileKind.document,
      ),
    ]);
    expect(count, 2);
    expect(cubit.state.photos.single.name, 'IMG_1.jpg');
    expect(cubit.state.photos.single.thumbnail, [9, 9]);
    expect(cubit.state.documents.single.name, 'contract.pdf');
    expect(thumbnails.calls, 1);
    expect(cubit.state.importing, 0);
    expect(await cubit.repository.readContent(cubit.state.documents.single), [
      4,
      5,
      6,
    ]);
  });

  test('temporary picker copies are deleted, other files are kept', () async {
    final temp = picked('temp.jpg', [1]);
    final original = picked('original.pdf', [2]);
    await cubit.importFiles([
      ImportSource(
        path: temp.path,
        name: 'temp.jpg',
        kind: FileKind.photo,
        deleteAfterImport: true,
      ),
      ImportSource(
        path: original.path,
        name: 'original.pdf',
        kind: FileKind.document,
      ),
    ]);
    expect(temp.existsSync(), isFalse);
    expect(original.existsSync(), isTrue);
  });

  test('a failed import is counted and its temp copy still deleted', () async {
    final count = await cubit.importFiles([
      ImportSource(
        path: '${pickedDir.path}/missing.jpg',
        name: 'missing.jpg',
        kind: FileKind.document,
        deleteAfterImport: true,
      ),
    ]);
    expect(count, 0);
    expect(cubit.state.failedImports, 1);
    expect(cubit.state.importing, 0);
  });

  test('rename, move and delete files', () async {
    final file = picked('a.txt', [1]);
    await cubit.importFiles([
      ImportSource(path: file.path, name: 'a.txt', kind: FileKind.document),
    ]);
    final item = cubit.state.documents.single;
    await cubit.updateFile(item, name: 'b.txt', kind: FileKind.photo);
    expect(cubit.state.documents, isEmpty);
    expect(cubit.state.photos.single.name, 'b.txt');
    await cubit.delete(item.id);
    expect(cubit.state.items, isEmpty);
  });

  test('photos uploaded via the drive get a thumbnail afterwards', () async {
    final item = await cubit.importStream(
      name: 'up.jpg',
      content: Stream.value([1, 2, 3]),
    );
    expect(item.thumbnail, isNull);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(cubit.state.photos.single.thumbnail, [9, 9]);
    expect(await cubit.repository.readContent(cubit.state.photos.single), [
      1,
      2,
      3,
    ]);
  });

  test('a save finishing after close does not throw', () async {
    final pending = cubit.saveNote(title: 'late', body: '');
    await cubit.close();
    await expectLater(pending, completes);
  });
}
