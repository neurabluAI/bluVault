import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/lock/data/vault_session.dart';
import 'package:mobilevault/features/vault/data/note_repository.dart';
import 'package:mobilevault/features/vault/logic/notes_cubit.dart';
import 'package:mobilevault/utils/crypto_service.dart';

import '../../helpers/fakes.dart';

void main() {
  final crypto = CryptoService();
  late NotesCubit cubit;

  setUp(() async {
    final repo = NoteRepository(
      session: VaultSession(crypto.newKey()),
      storage: await tempStorage(),
      crypto: crypto,
    );
    cubit = NotesCubit(repo);
  });
  tearDown(deleteTempDirs);

  test('starts loading, then ready with no notes', () async {
    expect(cubit.state.status, NotesStatus.loading);
    await cubit.load();
    expect(cubit.state.status, NotesStatus.ready);
    expect(cubit.state.notes, isEmpty);
  });

  test('save creates, then updates the same note', () async {
    await cubit.load();
    final created = await cubit.save(title: 'a', body: '1');
    final updated = await cubit.save(existing: created, title: 'a', body: '2');
    expect(updated.id, created.id);
    expect(cubit.state.notes.single.body, '2');
  });

  test('delete removes the note', () async {
    await cubit.load();
    final note = await cubit.save(title: 'a', body: '');
    await cubit.delete(note.id);
    expect(cubit.state.notes, isEmpty);
  });

  test('a save finishing after close does not throw', () async {
    await cubit.load();
    final pending = cubit.save(title: 'late', body: '');
    await cubit.close();
    await expectLater(pending, completes);
  });
}
