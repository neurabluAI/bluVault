import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/file_item.dart';
import 'package:mobilevault/features/vault/data/folder_item.dart';
import 'package:mobilevault/features/vault/data/note.dart';
import 'package:mobilevault/features/vault/data/vault_item.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';
import 'package:mobilevault/utils/vault_storage.dart';

import '../../helpers/fakes.dart';

void main() {
  final crypto = CryptoService();
  late VaultStorage storage;
  late VaultSession session;
  late VaultCubit vault;

  VaultRepository repo() =>
      VaultRepository(session: session, storage: storage, crypto: crypto);

  setUp(() async {
    storage = await tempStorage();
    session = VaultSession(crypto.newKey());
    vault = VaultCubit(repo());
    await vault.load();
  });
  tearDown(deleteTempDirs);

  test('folders and their contents survive a reload', () async {
    final taxes = await vault.createFolder(
      name: 'Taxes',
      section: VaultSection.files,
    );
    final y2025 = await vault.createFolder(
      name: '2025',
      section: VaultSection.files,
      parentId: taxes.id,
    );
    await vault.importStream(
      name: 'scan.pdf',
      content: Stream.value([1, 2]),
      folderId: y2025.id,
    );
    await vault.saveNote(title: 'n', body: '', folderId: null);

    final reloaded = VaultCubit(repo());
    await reloaded.load();
    final s = reloaded.state;
    expect(s.foldersIn(VaultSection.files, null).single.name, 'Taxes');
    expect(s.foldersIn(VaultSection.files, taxes.id).single.name, '2025');
    expect(s.documentsIn(y2025.id).single.name, 'scan.pdf');
    expect(s.documentsIn(null), isEmpty);
    expect(s.notesIn(null).single.title, 'n');
    expect(s.pathTo(y2025.id).map((f) => f.name), ['Taxes', '2025']);
  });

  test('moving items and folders, but never a folder into itself', () async {
    final a = await vault.createFolder(name: 'A', section: VaultSection.notes);
    final b = await vault.createFolder(
      name: 'B',
      section: VaultSection.notes,
      parentId: a.id,
    );
    final note = await vault.saveNote(title: 't', body: '');
    await vault.moveItem(note, b.id);
    expect(vault.state.notesIn(b.id).single.id, note.id);

    expect(vault.canMove(a, b.id), isFalse); // into its own child
    expect(vault.canMove(a, a.id), isFalse);
    expect(() => vault.moveItem(a, b.id), throwsArgumentError);

    final photosFolder = await vault.createFolder(
      name: 'P',
      section: VaultSection.photos,
    );
    expect(vault.canMove(note, photosFolder.id), isFalse); // other section

    await vault.moveItem(b, null);
    expect(vault.state.foldersIn(VaultSection.notes, null).length, 2);
  });

  test('moving a file to the other section puts it at its top level', () async {
    final f = await vault.createFolder(name: 'F', section: VaultSection.files);
    final file = await vault.importStream(
      name: 'a.txt',
      content: Stream.value([1]),
      folderId: f.id,
    );
    final moved = await vault.updateFile(file, kind: FileKind.photo);
    expect(moved.folderId, isNull);
    expect(vault.state.photosIn(null).single.id, file.id);
  });

  test('deleting a folder deletes everything inside it', () async {
    final a = await vault.createFolder(name: 'A', section: VaultSection.files);
    final b = await vault.createFolder(
      name: 'B',
      section: VaultSection.files,
      parentId: a.id,
    );
    await vault.importStream(
      name: 'x.bin',
      content: Stream.value([1]),
      folderId: b.id,
    );
    final keep = await vault.importStream(
      name: 'keep.bin',
      content: Stream.value([2]),
    );
    await vault.delete(a.id);
    expect(vault.state.items.map((i) => i.id), [keep.id]);
    final reloaded = VaultCubit(repo());
    await reloaded.load();
    expect(reloaded.state.items.map((i) => i.id), [keep.id]);
  });

  test('copying a folder copies everything with new keys', () async {
    final a = await vault.createFolder(name: 'A', section: VaultSection.files);
    final inner = await vault.createFolder(
      name: 'Inner',
      section: VaultSection.files,
      parentId: a.id,
    );
    final file = await vault.importStream(
      name: 'x.bin',
      content: Stream.value([7, 8, 9]),
      folderId: inner.id,
    );
    final copy = await vault.copyItem(a, name: 'A copy') as FolderItem;

    final copiedInner = vault.state
        .foldersIn(VaultSection.files, copy.id)
        .single;
    expect(copiedInner.name, 'Inner');
    expect(copiedInner.id, isNot(inner.id));
    final copiedFile = vault.state.documentsIn(copiedInner.id).single;
    expect(copiedFile.id, isNot(file.id));
    expect(await vault.repository.readContent(copiedFile), [7, 8, 9]);

    // The copy is independent: deleting the original keeps it.
    await vault.delete(a.id);
    expect(await vault.repository.readContent(copiedFile), [7, 8, 9]);
  });

  test('copying notes and files between sections', () async {
    final note = await vault.saveNote(title: 'n', body: 'body');
    final copy = await vault.copyItem(note, name: 'n2') as Note;
    expect(copy.body, 'body');
    expect(vault.state.notesIn(null).length, 2);

    final doc = await vault.importStream(
      name: 'p.jpg',
      content: Stream.value([1]),
      kind: FileKind.document,
    );
    final photo = await vault.copyItem(doc, section: VaultSection.photos);
    expect((photo as FileItem).kind, FileKind.photo);
  });

  test('items whose folder is missing are shown at the top level', () async {
    final f = await vault.createFolder(name: 'F', section: VaultSection.files);
    await vault.importStream(
      name: 'orphan.txt',
      content: Stream.value([1]),
      folderId: f.id,
    );
    // Simulate a lost/damaged folder blob.
    await storage.deleteItem(f.id);
    final reloaded = VaultCubit(repo());
    await reloaded.load();
    expect(reloaded.state.documentsIn(null).single.name, 'orphan.txt');
  });
}
