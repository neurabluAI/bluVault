import 'dart:convert';
import 'dart:typed_data';

import '../../vault/data/file_item.dart';
import '../../vault/data/note.dart';
import '../../vault/data/vault_item.dart';
import '../../vault/logic/vault_cubit.dart';

/// The three top-level folders of the network drive.
enum DriveFolder {
  /// Notes as Markdown files.
  notes('Notes'),

  /// Photos.
  photos('Photos'),

  /// Other files.
  files('Files');

  const DriveFolder(this.label);

  /// Folder name shown in Finder.
  final String label;

  /// Returns the folder named [label], or `null`.
  static DriveFolder? byLabel(String label) =>
      values.where((f) => f.label == label).firstOrNull;
}

/// Something at a path of the network drive.
sealed class DriveEntry {
  const DriveEntry();
}

/// The drive's root folder.
final class RootEntry extends DriveEntry {
  /// Creates the entry.
  const RootEntry();
}

/// One of the top-level folders.
final class FolderEntry extends DriveEntry {
  /// Creates the entry for [folder].
  const FolderEntry(this.folder);

  /// The folder.
  final DriveFolder folder;
}

/// A vault item shown as a file.
final class ItemEntry extends DriveEntry {
  /// Creates the entry.
  const ItemEntry(this.item, this.folder, this.name);

  /// The vault item.
  final VaultItem item;

  /// Folder it's shown in.
  final DriveFolder folder;

  /// File name shown in Finder.
  final String name;
}

/// A helper file Finder creates (`.DS_Store`, `._*`, …). Kept in memory for
/// the session only, never saved to the vault.
final class JunkEntry extends DriveEntry {
  /// Creates the entry.
  const JunkEntry(this.path, this.bytes);

  /// Full path.
  final String path;

  /// Content.
  final Uint8List bytes;
}

/// `/.metadata_never_index`: tells macOS Spotlight not to index the drive.
final class NeverIndexEntry extends DriveEntry {
  /// Creates the entry.
  const NeverIndexEntry();
}

/// Thrown for operations the drive doesn't support. [status] is the HTTP
/// status to answer with.
class DriveException implements Exception {
  /// Creates the exception.
  const DriveException(this.status, this.message);

  /// HTTP status code.
  final int status;

  /// Reason, for logs.
  final String message;

  @override
  String toString() => 'DriveException($status): $message';
}

/// Maps the vault onto a small virtual file system:
/// ```
/// /Notes/<title>.md
/// /Photos/<name>
/// /Files/<name>
/// ```
/// Reads and writes go through [VaultCubit], so the app's UI updates live
/// and everything is encrypted the same way as items added in the app.
class VaultDrive {
  /// Creates the drive over [vault].
  VaultDrive(this.vault, {Set<DriveFolder>? excluded})
    : excluded = excluded ?? <DriveFolder>{};

  /// The vault contents.
  final VaultCubit vault;

  /// Folders that are not shared.
  final Set<DriveFolder> excluded;

  /// Name of the Spotlight marker file at the root.
  static const String neverIndexName = '.metadata_never_index';

  static const int _maxJunkBytes = 10 * 1024 * 1024;
  final Map<String, Uint8List> _junk = {};
  Future<void> _changes = Future.value();

  /// Runs short changes (save, delete, rename) one at a time.
  ///
  /// Upload bodies are never received inside this queue: clients like
  /// Finder stream a file only as fast as they copy it, while sending other
  /// requests in between, so waiting for a body here would block everything.
  Future<T> _serialized<T>(Future<T> Function() change) {
    final result = _changes.then((_) => change());
    _changes = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Folders currently shared.
  List<DriveFolder> get sharedFolders =>
      DriveFolder.values.where((f) => !excluded.contains(f)).toList();

  /// Whether [name] is a helper file created by Finder or Windows.
  static bool isJunk(String name) =>
      name.startsWith('._') ||
      name.startsWith('.ql_') ||
      const {
        '.DS_Store',
        '.localized',
        '.Spotlight-V100',
        '.Trashes',
        '.fseventsd',
        '.TemporaryItems',
        '.hidden',
        '.VolumeIcon.icns',
        'desktop.ini',
        'Thumbs.db',
      }.contains(name);

  /// Returns the entry at [segments] (decoded path parts), or `null`.
  DriveEntry? resolve(List<String> segments) {
    final path = segments.join('/');
    final junk = _junk[path];
    if (junk != null) return JunkEntry(path, junk);
    if (segments.isEmpty) return const RootEntry();
    if (segments.any((s) => s == '..' || s == '.' || s.isEmpty)) return null;
    if (segments.length == 1 && segments.single == neverIndexName) {
      return const NeverIndexEntry();
    }
    final folder = DriveFolder.byLabel(segments.first);
    if (folder == null || excluded.contains(folder)) return null;
    if (segments.length == 1) return FolderEntry(folder);
    if (segments.length != 2) return null;
    // Finder treats names case-insensitively, and so do we.
    final wanted = segments[1].toLowerCase();
    return entriesOf(folder)
        .where((e) => e.name.toLowerCase() == wanted)
        .firstOrNull;
  }

  /// The items in [folder] with unique, file-system-safe names.
  ///
  /// Names are assigned oldest first, so an item keeps its name when newer
  /// items with the same name appear ("Report.pdf", "Report (2).pdf").
  List<ItemEntry> entriesOf(DriveFolder folder) {
    final items =
        vault.state.items.where((i) => _folderOf(i) == folder).toList()
          ..sort((a, b) {
            final byDate = a.createdAt.compareTo(b.createdAt);
            return byDate != 0 ? byDate : a.id.compareTo(b.id);
          });
    final used = <String>{};
    return [
      for (final item in items)
        ItemEntry(item, folder, _unique(_baseName(item), used)),
    ];
  }

  /// Size in bytes of the file at [entry].
  int sizeOf(DriveEntry entry) => switch (entry) {
    ItemEntry(item: final Note note) => utf8.encode(note.body).length,
    ItemEntry(item: final FileItem file) => file.size,
    JunkEntry(:final bytes) => bytes.length,
    _ => 0,
  };

  /// MIME type of the file at [entry].
  String contentTypeOf(DriveEntry entry) => switch (entry) {
    ItemEntry(item: Note()) => 'text/markdown; charset=utf-8',
    ItemEntry(item: final FileItem file) => file.mimeType,
    _ => 'application/octet-stream',
  };

  /// Streams the content of [entry] from [start] up to (not including)
  /// [end].
  Stream<List<int>> read(DriveEntry entry, int start, int end) {
    switch (entry) {
      case ItemEntry(item: final FileItem file):
        return vault.repository.openContent(file, start: start, end: end);
      case ItemEntry(item: final Note note):
        return Stream.value(utf8.encode(note.body).sublist(start, end));
      case JunkEntry(:final bytes):
        return Stream.value(bytes.sublist(start, end));
      default:
        return const Stream.empty();
    }
  }

  /// Writes [body] to [segments]. Returns `true` if a new file was created.
  ///
  /// Throws [DriveException] for paths that can't hold files.
  Future<bool> put(List<String> segments, Stream<List<int>> body) async {
    if (segments.isEmpty) throw const DriveException(405, 'root');
    final name = segments.last;
    if (isJunk(name)) return _putJunk(segments.join('/'), body);

    // Files dropped onto the root go to Files.
    final List<String> target = segments.length == 1
        ? [DriveFolder.files.label, name]
        : segments;
    if (target.length != 2) throw const DriveException(409, 'no subfolders');
    final folder = DriveFolder.byLabel(target.first);
    if (folder == null || excluded.contains(folder)) {
      throw const DriveException(409, 'unknown folder');
    }

    if (folder == DriveFolder.notes) {
      // Receive the whole body first, then save in the change queue.
      final text = await utf8.decoder.bind(body).join();
      return _serialized(() async {
        if (resolve(target) case ItemEntry(item: final Note note)) {
          await vault.saveNote(existing: note, title: note.title, body: text);
          return false;
        }
        await vault.saveNote(title: _stripMarkdownExtension(name), body: text);
        return true;
      });
    }

    // Encrypt the upload as a new item while it streams in (outside the
    // queue), then replace whatever had this name before.
    final before = resolve(target);
    final created = await vault.importStream(
      name: name,
      content: body,
      kind: folder == DriveFolder.photos ? FileKind.photo : FileKind.document,
    );
    return _serialized(() async {
      final stale = <String>{
        if (before is ItemEntry) before.item.id,
        for (final e in entriesOf(folder))
          if (e.item.id != created.id &&
              e.item is FileItem &&
              (e.item as FileItem).name.toLowerCase() == name.toLowerCase())
            e.item.id,
      };
      for (final id in stale) {
        await vault.delete(id);
      }
      return before == null;
    });
  }

  /// Deletes [entry].
  Future<void> delete(DriveEntry entry) => _serialized(() => _delete(entry));

  Future<void> _delete(DriveEntry entry) async {
    switch (entry) {
      case ItemEntry(:final item):
        await vault.delete(item.id);
      case JunkEntry(:final path):
        _junk.remove(path);
      default:
        throw const DriveException(403, 'cannot delete folders');
    }
  }

  /// Renames or moves [entry] to [destination]. Returns `true` if the
  /// destination didn't exist before.
  Future<bool> move(
    DriveEntry entry,
    List<String> destination, {
    required bool overwrite,
  }) => _serialized(() => _move(entry, destination, overwrite: overwrite));

  Future<bool> _move(
    DriveEntry entry,
    List<String> destination, {
    required bool overwrite,
  }) async {
    if (destination.isEmpty) throw const DriveException(403, 'root');
    if (entry is JunkEntry) {
      _junk.remove(entry.path);
      _junk[destination.join('/')] = entry.bytes;
      return true;
    }
    if (entry is! ItemEntry) throw const DriveException(403, 'folders');
    if (destination.length != 2) throw const DriveException(409, 'subfolder');
    final folder = DriveFolder.byLabel(destination.first);
    if (folder == null || excluded.contains(folder)) {
      throw const DriveException(409, 'unknown folder');
    }
    final isNote = entry.item is Note;
    if (isNote != (folder == DriveFolder.notes)) {
      throw const DriveException(403, 'notes and files cannot be mixed');
    }
    final name = destination.last;
    final existing = resolve(destination);
    if (existing is ItemEntry && existing.item.id == entry.item.id) {
      return false;
    }
    if (existing != null) {
      if (!overwrite) throw const DriveException(412, 'exists');
      await _delete(existing);
    }
    switch (entry.item) {
      case final Note note:
        await vault.saveNote(
          existing: note,
          title: _stripMarkdownExtension(name),
          body: note.body,
        );
      case final FileItem file:
        await vault.updateFile(
          file,
          name: name,
          kind: folder == DriveFolder.photos
              ? FileKind.photo
              : FileKind.document,
        );
    }
    return existing == null;
  }

  Future<bool> _putJunk(String path, Stream<List<int>> body) async {
    final builder = BytesBuilder(copy: false);
    await for (final data in body) {
      builder.add(data);
      if (builder.length > _maxJunkBytes) {
        throw const DriveException(507, 'helper file too large');
      }
    }
    final total = _junk.values.fold<int>(0, (sum, b) => sum + b.length);
    if (total + builder.length > _maxJunkBytes) {
      throw const DriveException(507, 'too many helper files');
    }
    final created = !_junk.containsKey(path);
    _junk[path] = builder.takeBytes();
    return created;
  }

  static DriveFolder _folderOf(VaultItem item) => switch (item) {
    Note() => DriveFolder.notes,
    FileItem(kind: FileKind.photo) => DriveFolder.photos,
    _ => DriveFolder.files,
  };

  static String _baseName(VaultItem item) => switch (item) {
    final Note note => '${_sanitize(note.title, 'Untitled')}.md',
    final FileItem file => _sanitize(file.name, 'File'),
    _ => 'Item',
  };

  static String _stripMarkdownExtension(String name) =>
      name.toLowerCase().endsWith('.md')
      ? name.substring(0, name.length - 3)
      : name;

  /// Replaces characters that aren't allowed in file names.
  static String _sanitize(String name, String fallback) {
    final cleaned = name.replaceAll(RegExp(r'[/\\:\x00-\x1f\x7f]'), '-').trim();
    if (cleaned.isEmpty || cleaned == '.' || cleaned == '..') return fallback;
    return cleaned.length > 200 ? cleaned.substring(0, 200) : cleaned;
  }

  static String _unique(String name, Set<String> used) {
    var candidate = name;
    var n = 2;
    final dot = name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    while (!used.add(candidate.toLowerCase())) {
      candidate = '$stem ($n)$ext';
      n++;
    }
    return candidate;
  }
}
