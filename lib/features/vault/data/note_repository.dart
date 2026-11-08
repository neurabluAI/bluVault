import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/vault_storage.dart';
import '../../lock/data/vault_session.dart';
import 'note.dart';

/// Result of loading all notes.
class NotesLoadResult {
  /// Creates a result.
  const NotesLoadResult({required this.notes, required this.unreadable});

  /// Notes that were decrypted, newest first.
  final List<Note> notes;

  /// Number of blobs that couldn't be decrypted (damaged or foreign).
  final int unreadable;
}

/// Encrypts notes into blobs and decrypts them again.
///
/// Every note has its own random item key. The blob holds that key wrapped
/// with the vault master key, plus the note encrypted with the item key:
/// ```
/// { "v": 1, "k": <item key sealed with master key>, "d": <note sealed with item key> }
/// ```
/// Both are bound to the note id (AES-GCM associated data), so a blob
/// can't be moved to another file name without failing to decrypt.
class NoteRepository {
  /// Creates the repository for an unlocked [session].
  NoteRepository({
    required this._session,
    required this._storage,
    required this._crypto,
    this._uuid = const Uuid(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VaultSession _session;
  final VaultStorage _storage;
  final CryptoService _crypto;
  final Uuid _uuid;
  final DateTime Function() _clock;

  static const int _formatVersion = 1;

  /// Loads and decrypts all notes, newest first.
  Future<NotesLoadResult> loadAll() async {
    final notes = <Note>[];
    var unreadable = 0;
    for (final id in await _storage.listItemIds()) {
      final bytes = await _storage.readItem(id);
      if (bytes == null) continue;
      try {
        notes.add(await _decode(id, bytes));
      } on Object catch (e) {
        if (e is VaultLockedException) rethrow;
        unreadable++;
        developer.log('Item $id could not be read', name: 'vault');
      }
    }
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return NotesLoadResult(notes: notes, unreadable: unreadable);
  }

  /// Creates and stores a new note.
  Future<Note> create({required String title, required String body}) async {
    final now = _clock().toUtc();
    final note = Note(
      id: _uuid.v4(),
      title: title,
      body: body,
      createdAt: now,
      updatedAt: now,
    );
    await _write(note);
    return note;
  }

  /// Stores [note] with a new modification time and returns it.
  Future<Note> update(Note note) async {
    final updated = note.copyWith(updatedAt: _clock().toUtc());
    await _write(updated);
    return updated;
  }

  /// Deletes the note with [id].
  Future<void> delete(String id) => _storage.deleteItem(id);

  Future<void> _write(Note note) async {
    final bytes = await _encode(note);
    await _storage.writeItem(note.id, bytes);
  }

  Future<Uint8List> _encode(Note note) {
    return _session.useKey((masterKey) async {
      final aad = utf8.encode(note.id);
      final itemKey = _crypto.newKey();
      try {
        final wrappedKey = await _crypto.seal(masterKey, itemKey, aad: aad);
        final data = await _crypto.seal(
          itemKey,
          utf8.encode(jsonEncode(note.toJson())),
          aad: aad,
        );
        final blob = {
          'v': _formatVersion,
          'k': wrappedKey.toJson(),
          'd': data.toJson(),
        };
        return Uint8List.fromList(utf8.encode(jsonEncode(blob)));
      } finally {
        CryptoService.wipe(itemKey);
      }
    });
  }

  Future<Note> _decode(String id, Uint8List bytes) {
    return _session.useKey((masterKey) async {
      final blob = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      if (blob['v'] != _formatVersion) {
        throw FormatException('Unknown blob version ${blob['v']}');
      }
      final aad = utf8.encode(id);
      final itemKey = await _crypto.open(
        masterKey,
        SealedBox.fromJson(blob['k'] as Map<String, dynamic>),
        aad: aad,
      );
      try {
        final clear = await _crypto.open(
          itemKey,
          SealedBox.fromJson(blob['d'] as Map<String, dynamic>),
          aad: aad,
        );
        final note = Note.fromJson(
          jsonDecode(utf8.decode(clear)) as Map<String, dynamic>,
        );
        CryptoService.wipe(clear);
        if (note.id != id) throw const FormatException('Id mismatch');
        return note;
      } finally {
        CryptoService.wipe(itemKey);
      }
    });
  }
}
