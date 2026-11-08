import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:mime/mime.dart';
import 'package:uuid/uuid.dart';

import '../../../utils/crypto_service.dart';
import '../../../utils/vault_storage.dart';
import '../../lock/data/vault_session.dart';
import 'file_item.dart';
import 'folder_item.dart';
import 'note.dart';
import 'vault_item.dart';

/// Result of loading all items.
class VaultLoadResult {
  /// Creates a result.
  const VaultLoadResult({required this.items, required this.unreadable});

  /// Items that were decrypted, newest first.
  final List<VaultItem> items;

  /// Number of blobs that couldn't be decrypted (damaged or foreign).
  final int unreadable;
}

/// Thrown when stored file content is missing or doesn't match its metadata.
class CorruptContentException implements Exception {
  /// Creates the exception.
  const CorruptContentException(this.message);

  /// What is wrong, for logs only.
  final String message;

  @override
  String toString() => 'CorruptContentException: $message';
}

/// Encrypts vault items into blobs and decrypts them again.
///
/// Every item has its own random item key. The metadata blob holds that key
/// wrapped with the vault master key, plus the item's metadata encrypted
/// with the item key:
/// ```
/// items/<id>.bin        { "v": 1, "k": <item key ⟵ master key>, "d": <metadata ⟵ item key> }
/// items/<id>.chunks/<n> nonce ‖ ciphertext ‖ tag   (file content, ⟵ item key)
/// ```
/// The metadata is bound to the item id, and every chunk to `id:index`
/// (AES-GCM associated data), so blobs and chunks can't be moved or
/// swapped without failing to decrypt. File content is written first and
/// the metadata last, so an interrupted import leaves no visible item.
class VaultRepository {
  /// Creates the repository for an unlocked session.
  VaultRepository({
    required this._session,
    required this._storage,
    required this._crypto,
    this._uuid = const Uuid(),
    DateTime Function()? clock,
    this.chunkSize = defaultChunkSize,
  }) : _clock = clock ?? DateTime.now;

  final VaultSession _session;
  final VaultStorage _storage;
  final CryptoService _crypto;
  final Uuid _uuid;
  final DateTime Function() _clock;

  /// Plaintext bytes per content chunk for new files.
  final int chunkSize;

  /// Default chunk size: 256 KiB.
  static const int defaultChunkSize = 256 * 1024;

  static const int _formatVersion = 1;
  static const int _nonceLength = 12;
  static const int _macLength = 16;

  // ---------------------------------------------------------------- loading

  /// Loads and decrypts the metadata of all items, newest first.
  Future<VaultLoadResult> loadAll() async {
    final items = <VaultItem>[];
    var unreadable = 0;
    for (final id in await _storage.listItemIds()) {
      final bytes = await _storage.readItem(id);
      if (bytes == null) continue;
      try {
        items.add((await _readMeta(id, bytes)).item);
      } on Object catch (e) {
        if (e is VaultLockedException) rethrow;
        unreadable++;
        developer.log('Item $id could not be read', name: 'vault');
      }
    }
    items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return VaultLoadResult(items: items, unreadable: unreadable);
  }

  /// Removes content left behind by interrupted imports.
  Future<void> cleanUp() => _storage.deleteOrphanedChunks();

  // ------------------------------------------------------------------ notes

  /// Creates and stores a new note.
  Future<Note> createNote({
    required String title,
    required String body,
    String? folderId,
  }) async {
    final now = _clock().toUtc();
    final note = Note(
      id: _uuid.v4(),
      title: title,
      body: body,
      folderId: folderId,
      createdAt: now,
      updatedAt: now,
    );
    await _writeMeta(note, _crypto.newKey());
    return note;
  }

  /// Stores [note] with a new modification time and returns it.
  Future<Note> updateNote(Note note) async {
    final updated = note.copyWith(updatedAt: _clock().toUtc());
    // Notes have no content chunks, so a fresh item key is fine.
    await _writeMeta(updated, _crypto.newKey());
    return updated;
  }

  // ------------------------------------------------------------------ files

  /// Encrypts [content] as a new file item and returns it.
  ///
  /// [mimeType] is guessed from [name] when not given. [kind] defaults to
  /// photo for images and document for everything else. [thumbnail] is an
  /// optional small preview.
  Future<FileItem> importStream({
    required String name,
    required Stream<List<int>> content,
    String? mimeType,
    FileKind? kind,
    Uint8List? thumbnail,
    String? folderId,
  }) async {
    final id = _uuid.v4();
    final itemKey = _crypto.newKey();
    try {
      var index = 0;
      var size = 0;
      final buffer = BytesBuilder(copy: false);
      Uint8List? head;

      Future<void> flush(Uint8List chunk) async {
        head ??= chunk.length > 64 ? chunk.sublist(0, 64) : chunk;
        await _writeChunk(id, index, chunk, itemKey);
        index++;
      }

      await for (final data in content) {
        size += data.length;
        buffer.add(data);
        while (buffer.length >= chunkSize) {
          final all = buffer.takeBytes();
          await flush(Uint8List.sublistView(all, 0, chunkSize));
          if (all.length > chunkSize) {
            buffer.add(Uint8List.sublistView(all, chunkSize));
          }
        }
      }
      if (buffer.isNotEmpty || index == 0) await flush(buffer.takeBytes());

      final type =
          mimeType ??
          lookupMimeType(name, headerBytes: head) ??
          'application/octet-stream';
      final now = _clock().toUtc();
      final item = FileItem(
        id: id,
        name: name,
        mimeType: type,
        size: size,
        kind:
            kind ??
            (type.startsWith('image/') || type.startsWith('video/')
                ? FileKind.photo
                : FileKind.document),
        chunkSize: chunkSize,
        chunkCount: index,
        folderId: folderId,
        createdAt: now,
        updatedAt: now,
        thumbnail: thumbnail,
      );
      await _writeMeta(item, itemKey);
      return item;
    } on Object {
      await _storage.deleteChunks(id);
      rethrow;
    } finally {
      CryptoService.wipe(itemKey);
    }
  }

  /// Renames [item], moves it between photos and documents or into another
  /// folder (pass `null` as [folderId] for the top level). The content
  /// stays untouched.
  Future<FileItem> updateFile(
    FileItem item, {
    String? name,
    FileKind? kind,
    Uint8List? thumbnail,
    Object? folderId = unchanged,
  }) async {
    final bytes = await _storage.readItem(item.id);
    if (bytes == null) throw const CorruptContentException('item missing');
    final meta = await _readMeta(item.id, bytes);
    try {
      final updated = (meta.item as FileItem).copyWith(
        name: name,
        kind: kind,
        thumbnail: thumbnail,
        folderId: folderId,
        updatedAt: _clock().toUtc(),
      );
      await _writeMeta(updated, meta.itemKey);
      return updated;
    } finally {
      CryptoService.wipe(meta.itemKey);
    }
  }

  /// Makes an independent copy of [item]: the content is decrypted and
  /// encrypted again with a new item key.
  Future<FileItem> copyFile(
    FileItem item, {
    String? name,
    FileKind? kind,
    String? folderId,
  }) => importStream(
    name: name ?? item.name,
    content: openContent(item),
    mimeType: item.mimeType,
    kind: kind ?? item.kind,
    thumbnail: item.thumbnail,
    folderId: folderId,
  );

  // ---------------------------------------------------------------- folders

  /// Creates a folder in [section], inside [parentId] or at the top level.
  Future<FolderItem> createFolder({
    required String name,
    required VaultSection section,
    String? parentId,
  }) async {
    final now = _clock().toUtc();
    final folder = FolderItem(
      id: _uuid.v4(),
      name: name,
      section: section,
      folderId: parentId,
      createdAt: now,
      updatedAt: now,
    );
    await _writeMeta(folder, _crypto.newKey());
    return folder;
  }

  /// Renames [folder] or moves it (pass `null` as [parentId] for the top
  /// level).
  Future<FolderItem> updateFolder(
    FolderItem folder, {
    String? name,
    Object? parentId = unchanged,
  }) async {
    final updated = folder.copyWith(
      name: name,
      folderId: parentId,
      updatedAt: _clock().toUtc(),
    );
    await _writeMeta(updated, _crypto.newKey());
    return updated;
  }

  /// Streams the decrypted content of [item] from byte [start] up to (not
  /// including) [end]. Only the chunks covering that range are decrypted.
  Stream<Uint8List> openContent(
    FileItem item, {
    int start = 0,
    int? end,
  }) async* {
    final stop = end ?? item.size;
    if (start < 0 || stop > item.size || start > stop) {
      throw RangeError('Invalid range $start-$stop of ${item.size}');
    }
    if (start == stop) return;
    final itemKey = await _itemKey(item.id);
    try {
      final first = start ~/ item.chunkSize;
      final last = (stop - 1) ~/ item.chunkSize;
      for (var index = first; index <= last; index++) {
        final chunk = await _readChunk(item, index, itemKey);
        final chunkStart = index * item.chunkSize;
        final from = index == first ? start - chunkStart : 0;
        final to = index == last ? stop - chunkStart : chunk.length;
        yield Uint8List.sublistView(chunk, from, to);
      }
    } finally {
      CryptoService.wipe(itemKey);
    }
  }

  /// Decrypts the whole content of [item] into memory.
  Future<Uint8List> readContent(FileItem item) async {
    final builder = BytesBuilder(copy: false);
    await openContent(item).forEach(builder.add);
    return builder.takeBytes();
  }

  // ----------------------------------------------------------------- common

  /// Deletes the item with [id], including file content.
  Future<void> delete(String id) => _storage.deleteItem(id);

  Future<void> _writeMeta(VaultItem item, Uint8List itemKey) {
    return _session.useKey((masterKey) async {
      final aad = utf8.encode(item.id);
      final wrappedKey = await _crypto.seal(masterKey, itemKey, aad: aad);
      final data = await _crypto.seal(
        itemKey,
        utf8.encode(jsonEncode(item.toJson())),
        aad: aad,
      );
      final blob = {
        'v': _formatVersion,
        'k': wrappedKey.toJson(),
        'd': data.toJson(),
      };
      await _storage.writeItem(
        item.id,
        Uint8List.fromList(utf8.encode(jsonEncode(blob))),
      );
    });
  }

  Future<({VaultItem item, Uint8List itemKey})> _readMeta(
    String id,
    Uint8List bytes,
  ) {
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
        final json = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
        CryptoService.wipe(clear);
        // Items written before files existed have no type and are notes.
        final item = switch (json['type']) {
          FileItem.type => FileItem.fromJson(json),
          FolderItem.type => FolderItem.fromJson(json),
          _ => Note.fromJson(json),
        };
        if (item.id != id) throw const FormatException('Id mismatch');
        return (item: item, itemKey: itemKey);
      } on Object {
        CryptoService.wipe(itemKey);
        rethrow;
      }
    });
  }

  Future<Uint8List> _itemKey(String id) async {
    final bytes = await _storage.readItem(id);
    if (bytes == null) throw const CorruptContentException('item missing');
    return (await _readMeta(id, bytes)).itemKey;
  }

  Future<void> _writeChunk(
    String id,
    int index,
    Uint8List plain,
    Uint8List itemKey,
  ) async {
    final box = await _crypto.seal(itemKey, plain, aad: _chunkAad(id, index));
    final out = BytesBuilder(copy: false)
      ..add(box.nonce)
      ..add(box.cipherText)
      ..add(box.mac);
    await _storage.writeChunk(id, index, out.takeBytes());
  }

  Future<Uint8List> _readChunk(
    FileItem item,
    int index,
    Uint8List itemKey,
  ) async {
    final raw = await _storage.readChunk(item.id, index);
    if (raw == null || raw.length < _nonceLength + _macLength) {
      throw CorruptContentException('chunk $index missing');
    }
    final box = SealedBox(
      nonce: Uint8List.sublistView(raw, 0, _nonceLength),
      cipherText: Uint8List.sublistView(
        raw,
        _nonceLength,
        raw.length - _macLength,
      ),
      mac: Uint8List.sublistView(raw, raw.length - _macLength),
    );
    final plain = await _crypto.open(
      itemKey,
      box,
      aad: _chunkAad(item.id, index),
    );
    final isLast = index == item.chunkCount - 1;
    final expected = isLast
        ? item.size - index * item.chunkSize
        : item.chunkSize;
    if (plain.length != expected) {
      throw CorruptContentException('chunk $index has the wrong size');
    }
    return plain;
  }

  static List<int> _chunkAad(String id, int index) => utf8.encode('$id:$index');
}
