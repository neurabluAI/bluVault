import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Stores encrypted item blobs inside the app sandbox.
///
/// Layout:
/// ```
/// <app support>/vault/
///   vault_id          id of the vault these files belong to
///   items/<uuid>.bin            one encrypted metadata blob per item
///   items/<uuid>.chunks/<n>     encrypted content chunks of a file item
/// ```
/// This class only moves opaque bytes; it never sees plaintext.
class VaultStorage {
  /// Creates storage rooted at [root]. Use [open] in the app.
  VaultStorage(this.root);

  /// Opens the storage in the app's private Application Support directory.
  ///
  /// That directory is not exposed to the Files app (iOS) or to other apps
  /// and file managers (Android).
  static Future<VaultStorage> open() async {
    final support = await getApplicationSupportDirectory();
    final storage = VaultStorage(Directory('${support.path}/vault'));
    await storage._ensureDirs();
    return storage;
  }

  /// Root directory of the vault.
  final Directory root;

  static final RegExp _idPattern = RegExp(r'^[0-9a-f-]{36}$');

  Directory get _itemsDir => Directory('${root.path}/items');
  File get _vaultIdFile => File('${root.path}/vault_id');

  Future<void> _ensureDirs() => _itemsDir.create(recursive: true);

  File _itemFile(String id) {
    if (!_idPattern.hasMatch(id)) {
      throw ArgumentError.value(id, 'id', 'must be a UUID');
    }
    return File('${_itemsDir.path}/$id.bin');
  }

  /// Returns the id of the vault the stored files belong to, if any.
  Future<String?> readVaultId() async {
    if (!await _vaultIdFile.exists()) return null;
    return (await _vaultIdFile.readAsString()).trim();
  }

  /// Records which vault the stored files belong to.
  Future<void> writeVaultId(String id) async {
    await _ensureDirs();
    await _writeAtomically(_vaultIdFile, Uint8List.fromList(id.codeUnits));
  }

  /// Lists the ids of all stored items.
  Future<List<String>> listItemIds() async {
    if (!await _itemsDir.exists()) return const [];
    final ids = <String>[];
    await for (final entity in _itemsDir.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File && name.endsWith('.bin')) {
        final id = name.substring(0, name.length - 4);
        if (_idPattern.hasMatch(id)) ids.add(id);
      }
    }
    return ids;
  }

  /// Reads the encrypted blob of item [id], or `null` if it doesn't exist.
  Future<Uint8List?> readItem(String id) async {
    final file = _itemFile(id);
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  /// Writes the encrypted blob of item [id], replacing any previous version.
  Future<void> writeItem(String id, Uint8List bytes) async {
    await _ensureDirs();
    await _writeAtomically(_itemFile(id), bytes);
  }

  /// Deletes item [id] and its content chunks. Does nothing if it doesn't
  /// exist.
  Future<void> deleteItem(String id) async {
    final file = _itemFile(id);
    if (await file.exists()) await file.delete();
    await deleteChunks(id);
  }

  Directory _chunkDir(String id) {
    _itemFile(id); // validates the id
    return Directory('${_itemsDir.path}/$id.chunks');
  }

  /// Writes content chunk [index] of item [id].
  Future<void> writeChunk(String id, int index, Uint8List bytes) async {
    final dir = _chunkDir(id);
    await dir.create(recursive: true);
    await _writeAtomically(File('${dir.path}/$index'), bytes);
  }

  /// Reads content chunk [index] of item [id], or `null` if it's missing.
  Future<Uint8List?> readChunk(String id, int index) async {
    final file = File('${_chunkDir(id).path}/$index');
    if (!await file.exists()) return null;
    return file.readAsBytes();
  }

  /// Deletes all content chunks of item [id].
  Future<void> deleteChunks(String id) async {
    final dir = _chunkDir(id);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Deletes chunk folders that have no metadata blob, left behind by an
  /// import that was interrupted. Returns how many were removed.
  Future<int> deleteOrphanedChunks() async {
    if (!await _itemsDir.exists()) return 0;
    var removed = 0;
    await for (final entity in _itemsDir.list()) {
      final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (entity is! Directory || !name.endsWith('.chunks')) continue;
      final id = name.substring(0, name.length - '.chunks'.length);
      if (!_idPattern.hasMatch(id) || !await _itemFile(id).exists()) {
        await entity.delete(recursive: true);
        removed++;
      }
    }
    return removed;
  }

  /// Deletes every file of the vault.
  Future<void> wipe() async {
    if (await root.exists()) await root.delete(recursive: true);
    await _ensureDirs();
  }

  /// Writes to a temp file next to [target] and renames it, so a crash
  /// never leaves a half-written blob behind.
  Future<void> _writeAtomically(File target, Uint8List bytes) async {
    final tmp = File('${target.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(target.path);
  }
}
