import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/network_drive/webdav/vault_drive.dart';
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

  List<String> names(DriveFolder f) =>
      drive.entriesOf(f).map((e) => e.name).toList();

  test('duplicate names get a number, the oldest keeps the name', () async {
    await vault.importStream(name: 'Report.pdf', content: Stream.value([1]));
    await vault.importStream(name: 'Report.pdf', content: Stream.value([2]));
    await vault.importStream(name: 'report.pdf', content: Stream.value([3]));
    expect(names(DriveFolder.files), [
      'Report.pdf',
      'Report (2).pdf',
      'report (3).pdf',
    ]);
  });

  test('note titles become safe .md names', () async {
    await vault.saveNote(title: 'a/b:c', body: '');
    await vault.saveNote(title: '  ', body: 'x');
    expect(names(DriveFolder.notes), ['a-b-c.md', 'Untitled.md']);
  });

  test('lookups ignore case like Finder does', () async {
    await vault.importStream(name: 'Scan.PDF', content: Stream.value([1]));
    expect(drive.resolve(['Files', 'scan.pdf']), isA<ItemEntry>());
  });

  test('recognises Finder and Windows helper files', () {
    for (final name in ['._x', '.DS_Store', 'Thumbs.db', '.ql_abc']) {
      expect(VaultDrive.isJunk(name), isTrue, reason: name);
    }
    expect(VaultDrive.isJunk('.env'), isFalse);
    expect(VaultDrive.isJunk('notes.md'), isFalse);
  });
}
