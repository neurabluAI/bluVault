import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/network_drive/webdav/vault_drive.dart';
import 'package:mobilevault/features/vault/data/vault_item.dart';
import 'package:mobilevault/features/vault/data/vault_repository.dart';
import 'package:mobilevault/features/vault/logic/vault_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

void main() {
  late VaultCubit vault;
  late VaultDrive drive;

  setUp(() async {
    final crypto = CryptoService();
    var t = DateTime.utc(2026);
    vault = VaultCubit(
      VaultRepository(
        session: VaultSession(crypto.newKey()),
        storage: await tempStorage(),
        crypto: crypto,
        clock: () => t = t.add(const Duration(seconds: 1)),
      ),
    );
    await vault.load();
    drive = VaultDrive(vault);
  });
  tearDown(deleteTempDirs);

  List<String> names(List<String> path) =>
      drive.childrenOf(drive.resolve(path)!).map(drive.nameOf).toList();

  test('duplicate names get a number, the oldest keeps the name', () async {
    await vault.importStream(name: 'Report.pdf', content: Stream.value([1]));
    await vault.importStream(name: 'Report.pdf', content: Stream.value([2]));
    await vault.importStream(name: 'report.pdf', content: Stream.value([3]));
    expect(names(['Files']), [
      'Report.pdf',
      'Report (2).pdf',
      'report (3).pdf',
    ]);
  });

  test('folders come first and win name collisions', () async {
    await vault.importStream(name: 'Taxes', content: Stream.value([1]));
    await vault.createFolder(name: 'Taxes', section: VaultSection.files);
    expect(names(['Files']), ['Taxes', 'Taxes (2)']);
    expect(drive.resolve(['Files', 'Taxes']), isA<FolderEntry>());
  });

  test('nested paths resolve folder by folder', () async {
    final a = await vault.createFolder(name: 'A', section: VaultSection.files);
    final b = await vault.createFolder(
      name: 'B',
      section: VaultSection.files,
      parentId: a.id,
    );
    await vault.importStream(
      name: 'x.pdf',
      content: Stream.value([1]),
      folderId: b.id,
    );
    expect(drive.resolve(['Files', 'a', 'b', 'X.PDF']), isA<ItemEntry>());
    expect(drive.resolve(['Files', 'A', 'x.pdf']), isNull);
    expect(drive.resolve(['Files', 'A', 'B', 'x.pdf', 'deeper']), isNull);
  });

  test('note titles become safe .md names', () async {
    await vault.saveNote(title: 'a/b:c', body: '');
    await vault.saveNote(title: '  ', body: 'x');
    expect(names(['Notes']), ['a-b-c.md', 'Untitled.md']);
  });

  test('recognises Finder and Windows helper files', () {
    for (final name in ['._x', '.DS_Store', 'Thumbs.db', '.ql_abc']) {
      expect(VaultDrive.isJunk(name), isTrue, reason: name);
    }
    expect(VaultDrive.isJunk('.env'), isFalse);
  });
}
