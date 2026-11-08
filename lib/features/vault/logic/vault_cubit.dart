import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/file_item.dart';
import '../data/folder_item.dart';
import '../data/note.dart';
import '../data/picker_service.dart';
import '../data/thumbnail_generator.dart';
import '../data/vault_item.dart';
import '../data/vault_repository.dart';

/// Loading status of the vault contents.
enum VaultStatus {
  /// Items are being decrypted.
  loading,

  /// Items are available.
  ready,
}

/// State of the vault contents.
class VaultState extends Equatable {
  /// Creates the state.
  const VaultState({
    this.status = VaultStatus.loading,
    this.items = const [],
    this.unreadable = 0,
    this.importing = 0,
    this.failedImports = 0,
  });

  /// Loading status.
  final VaultStatus status;

  /// Decrypted item metadata, newest first.
  final List<VaultItem> items;

  /// Number of items that couldn't be decrypted.
  final int unreadable;

  /// Number of files currently being imported.
  final int importing;

  /// Number of files that failed to import in the last import run.
  final int failedImports;

  /// All notes, newest first.
  List<Note> get notes => items.whereType<Note>().toList();

  /// All photos, newest first.
  List<FileItem> get photos => items
      .whereType<FileItem>()
      .where((f) => f.kind == FileKind.photo)
      .toList();

  /// All documents, newest first.
  List<FileItem> get documents => items
      .whereType<FileItem>()
      .where((f) => f.kind == FileKind.document)
      .toList();

  /// All folders.
  List<FolderItem> get folders => items.whereType<FolderItem>().toList();

  /// The folder with [id], or `null`.
  FolderItem? folderById(String? id) => id == null
      ? null
      : items.whereType<FolderItem>().where((f) => f.id == id).firstOrNull;

  /// The folder [item] is shown in. Items whose folder is missing (e.g.
  /// damaged) or in another section are shown at the top level, so they
  /// never disappear.
  String? effectiveFolderId(VaultItem item) {
    final folder = folderById(item.folderId);
    return folder != null && folder.section == item.section ? folder.id : null;
  }

  /// Subfolders of [parentId] (or top-level folders) in [section], by name.
  List<FolderItem> foldersIn(VaultSection section, String? parentId) =>
      folders
          .where(
            (f) => f.section == section && effectiveFolderId(f) == parentId,
          )
          .toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Notes, photos or files (not folders) directly in [folderId] of
  /// [section], newest first.
  List<VaultItem> itemsIn(VaultSection section, String? folderId) => items
      .where(
        (i) =>
            i is! FolderItem &&
            i.section == section &&
            effectiveFolderId(i) == folderId,
      )
      .toList();

  /// Notes directly in [folderId].
  List<Note> notesIn(String? folderId) =>
      itemsIn(VaultSection.notes, folderId).cast<Note>();

  /// Photos and videos directly in [folderId].
  List<FileItem> photosIn(String? folderId) =>
      itemsIn(VaultSection.photos, folderId).cast<FileItem>();

  /// Documents directly in [folderId].
  List<FileItem> documentsIn(String? folderId) =>
      itemsIn(VaultSection.files, folderId).cast<FileItem>();

  /// Everything inside [folderId], at any depth (not the folder itself).
  List<VaultItem> descendantsOf(String folderId) {
    final result = <VaultItem>[];
    final pending = [folderId];
    while (pending.isNotEmpty) {
      final current = pending.removeLast();
      for (final item in items) {
        if (item.folderId == current) {
          result.add(item);
          if (item is FolderItem) pending.add(item.id);
        }
      }
    }
    return result;
  }

  /// The folders from the top level down to [folderId] ("Taxes › 2025").
  List<FolderItem> pathTo(String? folderId) {
    final path = <FolderItem>[];
    var current = folderById(folderId);
    while (current != null && path.length < 64) {
      path.insert(0, current);
      current = folderById(effectiveFolderId(current));
    }
    return path;
  }

  /// Returns a copy with the given fields replaced.
  VaultState copyWith({
    VaultStatus? status,
    List<VaultItem>? items,
    int? unreadable,
    int? importing,
    int? failedImports,
  }) => VaultState(
    status: status ?? this.status,
    items: items ?? this.items,
    unreadable: unreadable ?? this.unreadable,
    importing: importing ?? this.importing,
    failedImports: failedImports ?? this.failedImports,
  );

  @override
  List<Object?> get props => [
    status,
    items,
    unreadable,
    importing,
    failedImports,
  ];
}

/// Holds the decrypted item metadata while the vault is unlocked.
///
/// It lives only under the unlocked part of the widget tree, so locking the
/// vault closes it and drops everything decrypted.
class VaultCubit extends Cubit<VaultState> {
  /// Creates the cubit.
  VaultCubit(
    this.repository, {
    this._thumbnails = const EngineThumbnailGenerator(),
  }) : super(const VaultState());

  /// Repository for reading content (viewer, network drive).
  final VaultRepository repository;
  final ThumbnailGenerator _thumbnails;

  /// Photos bigger than this get no thumbnail (decoding needs the whole
  /// image in memory).
  static const int maxThumbnailSource = 40 * 1024 * 1024;

  /// Cleans up interrupted imports and decrypts all metadata.
  Future<void> load() async {
    await repository.cleanUp();
    final result = await repository.loadAll();
    _emit(
      state.copyWith(
        status: VaultStatus.ready,
        items: result.items,
        unreadable: result.unreadable,
      ),
    );
  }

  /// Creates a note, or updates it if [existing] is given. Returns the
  /// stored note.
  Future<Note> saveNote({
    Note? existing,
    required String title,
    required String body,
    String? folderId,
  }) async {
    final saved = existing == null
        ? await repository.createNote(
            title: title,
            body: body,
            folderId: folderId,
          )
        : await repository.updateNote(
            existing.copyWith(title: title, body: body),
          );
    _upsert(saved);
    return saved;
  }

  /// Encrypts the picked [sources] into the vault and deletes temporary
  /// plaintext copies. Returns how many were imported.
  Future<int> importFiles(
    List<ImportSource> sources, {
    String? folderId,
  }) async {
    if (sources.isEmpty) return 0;
    _emit(
      state.copyWith(
        importing: state.importing + sources.length,
        failedImports: 0,
      ),
    );
    var imported = 0;
    var failed = 0;
    for (final source in sources) {
      final file = File(source.path);
      try {
        Uint8List? thumbnail;
        if (source.kind == FileKind.photo &&
            await file.length() <= maxThumbnailSource) {
          thumbnail = await _thumbnails.create(await file.readAsBytes());
        }
        final item = await repository.importStream(
          name: source.name,
          content: file.openRead(),
          mimeType: source.mimeType,
          kind: source.kind,
          thumbnail: thumbnail,
          folderId: folderId,
        );
        _upsert(item);
        imported++;
      } on Object catch (e) {
        failed++;
        developer.log('Import failed', name: 'vault', error: e);
      } finally {
        if (source.deleteAfterImport) await _deleteQuietly(file);
        _emit(state.copyWith(importing: state.importing - 1));
      }
    }
    _emit(state.copyWith(failedImports: failed));
    return imported;
  }

  /// Encrypts [content] as a new file item (used by the network drive).
  Future<FileItem> importStream({
    required String name,
    required Stream<List<int>> content,
    FileKind? kind,
    String? folderId,
  }) async {
    final item = await repository.importStream(
      name: name,
      content: content,
      kind: kind,
      folderId: folderId,
    );
    _upsert(item);
    unawaited(_addThumbnail(item));
    return item;
  }

  /// Creates the preview of an uploaded photo afterwards, so the upload
  /// itself isn't slowed down. Failures only mean "no thumbnail".
  Future<void> _addThumbnail(FileItem item) async {
    if (!item.isImage || item.size == 0 || item.size > maxThumbnailSource) {
      return;
    }
    try {
      final thumbnail = await _thumbnails.create(
        await repository.readContent(item),
      );
      if (thumbnail == null || isClosed) return;
      // The item may have been replaced or deleted meanwhile.
      if (!state.items.any((i) => i.id == item.id)) return;
      _upsert(await repository.updateFile(item, thumbnail: thumbnail));
    } on Object catch (e) {
      developer.log('Thumbnail failed', name: 'vault', error: e);
    }
  }

  /// Renames a file, moves it between photos and documents, or into
  /// another folder. Moving it to the other section without a [folderId]
  /// puts it at that section's top level.
  Future<FileItem> updateFile(
    FileItem item, {
    String? name,
    FileKind? kind,
    Object? folderId = unchanged,
  }) async {
    final changesSection = kind != null && kind != item.kind;
    final updated = await repository.updateFile(
      item,
      name: name,
      kind: kind,
      folderId: changesSection && identical(folderId, unchanged)
          ? null
          : folderId,
    );
    _upsert(updated);
    return updated;
  }

  // ---------------------------------------------------------------- folders

  /// Creates a folder in [section], inside [parentId] or at the top level.
  Future<FolderItem> createFolder({
    required String name,
    required VaultSection section,
    String? parentId,
  }) async {
    final folder = await repository.createFolder(
      name: name,
      section: section,
      parentId: parentId,
    );
    _upsert(folder);
    return folder;
  }

  /// Renames [folder].
  Future<FolderItem> renameFolder(FolderItem folder, String name) async {
    final updated = await repository.updateFolder(folder, name: name);
    _upsert(updated);
    return updated;
  }

  /// Renames and/or moves [folder] in one step (`null` [parentId] = top
  /// level). Throws [ArgumentError] for a move into itself.
  Future<FolderItem> updateFolder(
    FolderItem folder, {
    String? name,
    Object? parentId = unchanged,
  }) async {
    if (!identical(parentId, unchanged) &&
        !canMove(folder, parentId as String?)) {
      throw ArgumentError.value(parentId, 'parentId', 'invalid target');
    }
    final updated = await repository.updateFolder(
      folder,
      name: name,
      parentId: parentId,
    );
    _upsert(updated);
    return updated;
  }

  /// Whether [item] may be moved into [folderId] (`null` = top level): the
  /// target must be in the same section, and a folder can't go into itself
  /// or one of its subfolders.
  bool canMove(VaultItem item, String? folderId) {
    if (folderId == null) return true;
    final target = state.folderById(folderId);
    if (target == null || target.section != item.section) return false;
    if (item is FolderItem) {
      if (target.id == item.id) return false;
      if (state.descendantsOf(item.id).any((d) => d.id == target.id)) {
        return false;
      }
    }
    return true;
  }

  /// Moves [item] into [folderId] (`null` = top level of its section).
  ///
  /// Throws [ArgumentError] if [canMove] says no.
  Future<VaultItem> moveItem(VaultItem item, String? folderId) async {
    if (!canMove(item, folderId)) {
      throw ArgumentError.value(folderId, 'folderId', 'invalid target');
    }
    final VaultItem moved = switch (item) {
      final Note note => await repository.updateNote(
        note.copyWith(folderId: folderId),
      ),
      final FileItem file => await repository.updateFile(
        file,
        folderId: folderId,
      ),
      final FolderItem folder => await repository.updateFolder(
        folder,
        parentId: folderId,
      ),
      _ => throw ArgumentError.value(item, 'item'),
    };
    _upsert(moved);
    return moved;
  }

  /// Copies [item] (a folder with everything inside it) into [folderId].
  /// [name] renames the copy; [section] moves a file copy between photos
  /// and files. Contents are re-encrypted with new keys.
  Future<VaultItem> copyItem(
    VaultItem item, {
    String? folderId,
    String? name,
    VaultSection? section,
  }) async {
    switch (item) {
      case final Note note:
        final copy = await repository.createNote(
          title: name ?? note.title,
          body: note.body,
          folderId: folderId,
        );
        _upsert(copy);
        return copy;
      case final FileItem file:
        final target = section ?? file.section;
        final copy = await repository.copyFile(
          file,
          name: name,
          kind: target == VaultSection.photos
              ? FileKind.photo
              : FileKind.document,
          folderId: folderId,
        );
        _upsert(copy);
        return copy;
      case final FolderItem folder:
        final copy = await createFolder(
          name: name ?? folder.name,
          section: folder.section,
          parentId: folderId,
        );
        final children = [
          ...state.foldersIn(folder.section, folder.id),
          ...state.itemsIn(folder.section, folder.id),
        ];
        for (final child in children) {
          await copyItem(child, folderId: copy.id);
        }
        return copy;
      default:
        throw ArgumentError.value(item, 'item');
    }
  }

  /// Deletes the item with [id]. Deleting a folder deletes everything in
  /// it.
  Future<void> delete(String id) async {
    final doomed = {id, for (final d in state.descendantsOf(id)) d.id};
    // Contents first, so an interruption never leaves hidden orphans.
    for (final itemId in doomed.where((d) => d != id)) {
      await repository.delete(itemId);
    }
    await repository.delete(id);
    _emit(
      state.copyWith(
        items: state.items.where((i) => !doomed.contains(i.id)).toList(),
      ),
    );
  }

  void _upsert(VaultItem item) {
    final others = state.items.where((i) => i.id != item.id);
    _emit(state.copyWith(status: VaultStatus.ready, items: [item, ...others]));
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } on Object catch (e) {
      developer.log('Temp file not deleted', name: 'vault', error: e);
    }
  }

  /// Work can finish after the vault locked and this cubit closed.
  void _emit(VaultState next) {
    if (!isClosed) emit(next);
  }
}
