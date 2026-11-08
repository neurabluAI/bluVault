import 'dart:convert';
import 'dart:typed_data';

import '../../vault/data/file_item.dart';
import '../../vault/data/folder_item.dart';
import '../../vault/data/note.dart';
import '../../vault/data/vault_item.dart';
import '../../vault/logic/vault_cubit.dart';

/// The three top-level folders of the network drive.
enum DriveFolder {
  /// Notes as Markdown files.
  notes('Notes', VaultSection.notes),

  /// Photos and videos.
  photos('Photos', VaultSection.photos),

  /// Other files.
  files('Files', VaultSection.files);

  const DriveFolder(this.label, this.section);

  /// Folder name shown in Finder.
  final String label;

  /// The vault section it shows.
  final VaultSection section;

  /// Returns the folder named [label], or `null`.
  static DriveFolder? byLabel(String label) =>
      values.where((f) => f.label == label).firstOrNull;

  /// Returns the drive folder showing [section].
  static DriveFolder of(VaultSection section) =>
      values.firstWhere((f) => f.section == section);
}

/// Something at a path of the network drive.
sealed class DriveEntry {
  const DriveEntry();

  /// Whether this is a folder (WebDAV collection).
  bool get isCollection => false;
}

/// The drive's root folder.
final class RootEntry extends DriveEntry {
  /// Creates the entry.
  const RootEntry();

  @override
  bool get isCollection => true;
}

/// One of the top-level folders (Notes, Photos, Files).
final class SectionEntry extends DriveEntry {
  /// Creates the entry for [folder].
  const SectionEntry(this.folder);

  /// The top-level folder.
  final DriveFolder folder;

  @override
  bool get isCollection => true;
}

/// A folder created in the vault.
final class FolderEntry extends DriveEntry {
  /// Creates the entry.
  const FolderEntry(this.folder, this.name);

  /// The vault folder.
  final FolderItem folder;

  /// Name shown in Finder.
  final String name;

  @override
  bool get isCollection => true;
}

/// A note or file shown as a file.
final class ItemEntry extends DriveEntry {
  /// Creates the entry.
  const ItemEntry(this.item, this.name);

  /// The vault item (a [Note] or a [FileItem]).
  final VaultItem item;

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

/// Maps the vault onto a virtual file system:
/// ```
/// /Notes/<folders…>/<title>.md
/// /Photos/<folders…>/<name>
/// /Files/<folders…>/<name>
/// ```
/// Reads and writes go through [VaultCubit], so the app's UI updates live
/// and everything is encrypted the same way as items added in the app.
class VaultDrive {
  /// Creates the drive over [vault].
  VaultDrive(this.vault, {Set<DriveFolder>? excluded})
    : excluded = excluded ?? <DriveFolder>{};

  /// The vault contents.
  final VaultCubit vault;

  /// Top-level folders that are not shared.
  final Set<DriveFolder> excluded;

  /// Name of the Spotlight marker file at the root.
  static const String neverIndexName = '.metadata_never_index';

  static const int _maxJunkBytes = 10 * 1024 * 1024;
  final Map<String, Uint8List> _junk = {};
  Future<void> _changes = Future.value();

  /// Runs changes (save, delete, move, copy) one at a time.
  ///
  /// Upload bodies are never received inside this queue: clients like
  /// Finder stream a file only as fast as they copy it, while sending other
  /// requests in between, so waiting for a body here would block everything.
  Future<T> _serialized<T>(Future<T> Function() change) {
    final result = _changes.then((_) => change());
    _changes = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Top-level folders currently shared.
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

  // ---------------------------------------------------------------- reading

  /// Returns the entry at [segments] (decoded path parts), or `null`.
  DriveEntry? resolve(List<String> segments) {
    final junk = _junk[segments.join('/')];
    if (junk != null) return JunkEntry(segments.join('/'), junk);
    if (segments.isEmpty) return const RootEntry();
    if (segments.any((s) => s == '..' || s == '.' || s.isEmpty)) return null;
    if (segments.length == 1 && segments.single == neverIndexName) {
      return const NeverIndexEntry();
    }
    final top = DriveFolder.byLabel(segments.first);
    if (top == null || excluded.contains(top)) return null;
    DriveEntry current = SectionEntry(top);
    for (final segment in segments.skip(1)) {
      final next = _child(current, segment);
      if (next == null) return null;
      current = next;
    }
    return current;
  }

  DriveEntry? _child(DriveEntry parent, String name) {
    final wanted = name.toLowerCase();
    return childrenOf(parent)
        .where((c) => _nameOf(c).toLowerCase() == wanted)
        .firstOrNull;
  }

  /// The entries directly inside the collection [parent], with unique,
  /// file-system-safe names.
  ///
  /// Folders are named first, then items oldest first, so an item keeps its
  /// name when newer ones with the same name appear ("Report (2).pdf").
  List<DriveEntry> childrenOf(DriveEntry parent) {
    switch (parent) {
      case RootEntry():
        return [for (final f in sharedFolders) SectionEntry(f)];
      case SectionEntry(:final folder):
        return _childrenIn(folder.section, null);
      case FolderEntry(:final folder):
        return _childrenIn(folder.section, folder.id);
      default:
        return const [];
    }
  }

  List<DriveEntry> _childrenIn(VaultSection section, String? folderId) {
    final state = vault.state;
    final used = <String>{};
    final folders = state.foldersIn(section, folderId).toList()
      ..sort(_oldestFirst);
    final items = state.itemsIn(section, folderId).toList()..sort(_oldestFirst);
    return [
      for (final f in folders)
        FolderEntry(
          f,
          _unique(_sanitize(f.name, 'Folder'), used, isFolder: true),
        ),
      for (final i in items) ItemEntry(i, _unique(_baseName(i), used)),
    ];
  }

  static int _oldestFirst(VaultItem a, VaultItem b) {
    final byDate = a.createdAt.compareTo(b.createdAt);
    return byDate != 0 ? byDate : a.id.compareTo(b.id);
  }

  static String _nameOf(DriveEntry entry) => switch (entry) {
    SectionEntry(:final folder) => folder.label,
    FolderEntry(:final name) => name,
    ItemEntry(:final name) => name,
    JunkEntry(:final path) => path.split('/').last,
    NeverIndexEntry() => neverIndexName,
    RootEntry() => '',
  };

  /// Name of [entry] as shown in Finder.
  String nameOf(DriveEntry entry) => _nameOf(entry);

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

  // ---------------------------------------------------------------- writing

  /// The section and folder a new entry at [segments] would go into.
  /// Files dropped onto the root go to Files.
  ({VaultSection section, String? folderId}) _target(List<String> segments) {
    if (segments.length == 1) {
      if (excluded.contains(DriveFolder.files)) {
        throw const DriveException(409, 'Files not shared');
      }
      return (section: VaultSection.files, folderId: null);
    }
    final parent = resolve(segments.sublist(0, segments.length - 1));
    return switch (parent) {
      SectionEntry(:final folder) => (section: folder.section, folderId: null),
      FolderEntry(:final folder) => (
        section: folder.section,
        folderId: folder.id,
      ),
      _ => throw const DriveException(409, 'parent folder missing'),
    };
  }

  /// Writes [body] to [segments]. Returns `true` if a new file was created.
  Future<bool> put(List<String> segments, Stream<List<int>> body) async {
    if (segments.isEmpty) throw const DriveException(405, 'root');
    final name = segments.last;
    if (isJunk(name)) return _putJunk(segments.join('/'), body);
    if (resolve(segments)?.isCollection ?? false) {
      throw const DriveException(405, 'is a folder');
    }
    final target = _target(segments);

    if (target.section == VaultSection.notes) {
      // Receive the whole body first, then save in the change queue.
      final text = await utf8.decoder.bind(body).join();
      return _serialized(() async {
        if (resolve(segments) case ItemEntry(item: final Note note)) {
          await vault.saveNote(existing: note, title: note.title, body: text);
          return false;
        }
        await vault.saveNote(
          title: _stripMarkdownExtension(name),
          body: text,
          folderId: target.folderId,
        );
        return true;
      });
    }

    // Encrypt the upload as a new item while it streams in (outside the
    // queue), then replace whatever had this name before.
    final before = resolve(segments);
    final created = await vault.importStream(
      name: name,
      content: body,
      kind: target.section == VaultSection.photos
          ? FileKind.photo
          : FileKind.document,
      folderId: target.folderId,
    );
    return _serialized(() async {
      final stale = <String>{
        if (before is ItemEntry) before.item.id,
        for (final i in vault.state.itemsIn(target.section, target.folderId))
          if (i.id != created.id &&
              i is FileItem &&
              i.name.toLowerCase() == name.toLowerCase())
            i.id,
      };
      for (final id in stale) {
        await vault.delete(id);
      }
      return before == null;
    });
  }

  /// Creates a folder at [segments].
  Future<void> mkcol(List<String> segments) => _serialized(() async {
    if (segments.length < 2) throw const DriveException(405, 'top level');
    if (resolve(segments) != null) throw const DriveException(405, 'exists');
    final target = _target(segments);
    await vault.createFolder(
      name: _sanitize(segments.last, 'Folder'),
      section: target.section,
      parentId: target.folderId,
    );
  });

  /// Deletes [entry]; folders with everything inside.
  Future<void> delete(DriveEntry entry) => _serialized(() => _delete(entry));

  Future<void> _delete(DriveEntry entry) async {
    switch (entry) {
      case ItemEntry(:final item):
        await vault.delete(item.id);
      case FolderEntry(:final folder):
        await vault.delete(folder.id);
      case JunkEntry(:final path):
        _junk.remove(path);
      default:
        throw const DriveException(403, 'cannot delete top-level folders');
    }
  }

  /// Renames or moves [entry] to [destination]. Returns `true` if the
  /// destination didn't exist before.
  Future<bool> move(
    DriveEntry entry,
    List<String> destination, {
    required bool overwrite,
  }) => _serialized(
    () => _transfer(entry, destination, overwrite: overwrite, copy: false),
  );

  /// Copies [entry] to [destination]; folders with everything inside
  /// unless [shallow]. Returns `true` if the destination didn't exist.
  Future<bool> copy(
    DriveEntry entry,
    List<String> destination, {
    required bool overwrite,
    bool shallow = false,
  }) => _serialized(
    () => _transfer(
      entry,
      destination,
      overwrite: overwrite,
      copy: true,
      shallow: shallow,
    ),
  );

  Future<bool> _transfer(
    DriveEntry entry,
    List<String> destination, {
    required bool overwrite,
    required bool copy,
    bool shallow = false,
  }) async {
    if (destination.isEmpty) throw const DriveException(403, 'root');
    if (entry is JunkEntry) {
      if (!copy) _junk.remove(entry.path);
      _junk[destination.join('/')] = entry.bytes;
      return true;
    }
    final VaultItem item = switch (entry) {
      ItemEntry(:final item) => item,
      FolderEntry(:final folder) => folder,
      _ => throw const DriveException(403, 'top-level folders are fixed'),
    };
    final target = _target(destination);
    final name = destination.last;

    // Notes stay notes; folders stay in their section.
    final isNote = item is Note;
    if (isNote != (target.section == VaultSection.notes)) {
      throw const DriveException(403, 'notes and files cannot be mixed');
    }
    if (item is FolderItem && item.section != target.section) {
      throw const DriveException(403, 'folders stay in their section');
    }
    if (!copy && !vault.canMove(item, target.folderId)) {
      throw const DriveException(409, 'cannot move a folder into itself');
    }

    final existing = resolve(destination);
    if (existing != null) {
      final existingId = switch (existing) {
        ItemEntry(:final item) => item.id,
        FolderEntry(:final folder) => folder.id,
        _ => null,
      };
      if (existingId == item.id) return false;
      if (!overwrite) throw const DriveException(412, 'exists');
      if (item is FolderItem &&
          existingId != null &&
          vault.state.descendantsOf(existingId).any((d) => d.id == item.id)) {
        throw const DriveException(409, 'would delete the source');
      }
      await _delete(existing);
    }

    final title = _stripMarkdownExtension(name);
    if (copy) {
      if (item is FolderItem && shallow) {
        await vault.createFolder(
          name: name,
          section: item.section,
          parentId: target.folderId,
        );
      } else {
        await vault.copyItem(
          item,
          folderId: target.folderId,
          name: isNote ? title : name,
          section: target.section,
        );
      }
      return existing == null;
    }

    switch (item) {
      case final Note note:
        await vault.saveNote(existing: note, title: title, body: note.body);
        if (note.folderId != target.folderId) {
          await vault.moveItem(
            vault.state.items.firstWhere((i) => i.id == note.id),
            target.folderId,
          );
        }
      case final FileItem file:
        await vault.updateFile(
          file,
          name: name,
          kind: target.section == VaultSection.photos
              ? FileKind.photo
              : FileKind.document,
          folderId: target.folderId,
        );
      case final FolderItem folder:
        await vault.updateFolder(
          folder,
          name: _sanitize(name, 'Folder'),
          parentId: target.folderId,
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

  static String _unique(
    String name,
    Set<String> used, {
    bool isFolder = false,
  }) {
    var candidate = name;
    var n = 2;
    final dot = isFolder ? -1 : name.lastIndexOf('.');
    final stem = dot > 0 ? name.substring(0, dot) : name;
    final ext = dot > 0 ? name.substring(dot) : '';
    while (!used.add(candidate.toLowerCase())) {
      candidate = '$stem ($n)$ext';
      n++;
    }
    return candidate;
  }
}
