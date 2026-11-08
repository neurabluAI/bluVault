import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/file_item.dart';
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
  }) async {
    final saved = existing == null
        ? await repository.createNote(title: title, body: body)
        : await repository.updateNote(
            existing.copyWith(title: title, body: body),
          );
    _upsert(saved);
    return saved;
  }

  /// Encrypts the picked [sources] into the vault and deletes temporary
  /// plaintext copies. Returns how many were imported.
  Future<int> importFiles(List<ImportSource> sources) async {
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
  }) async {
    final item = await repository.importStream(
      name: name,
      content: content,
      kind: kind,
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

  /// Renames a file or moves it between photos and documents.
  Future<FileItem> updateFile(
    FileItem item, {
    String? name,
    FileKind? kind,
  }) async {
    final updated = await repository.updateFile(item, name: name, kind: kind);
    _upsert(updated);
    return updated;
  }

  /// Deletes the item with [id].
  Future<void> delete(String id) async {
    await repository.delete(id);
    _emit(state.copyWith(items: state.items.where((i) => i.id != id).toList()));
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
