import 'dart:developer' as developer;
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'file_item.dart';

/// A picked file waiting to be encrypted into the vault.
class ImportSource {
  /// Creates a source.
  const ImportSource({
    required this.path,
    required this.name,
    required this.kind,
    this.mimeType,
    this.deleteAfterImport = false,
  });

  /// Path of the plaintext file.
  final String path;

  /// File name to store.
  final String name;

  /// Photo or document.
  final FileKind kind;

  /// MIME type if the picker knows it.
  final String? mimeType;

  /// Whether [path] is a temporary copy that must be deleted once the file
  /// is encrypted, so no plaintext stays on disk.
  final bool deleteAfterImport;
}

/// Opens the camera, photo library and file pickers.
abstract interface class PickerService {
  /// Takes a photo with the camera.
  Future<List<ImportSource>> takePhoto();

  /// Picks photos and videos from the photo library.
  Future<List<ImportSource>> pickPhotos();

  /// Picks files from the Files app / document provider.
  Future<List<ImportSource>> pickFiles();

  /// Deletes temporary copies the pickers may have left behind.
  Future<void> cleanUp();
}

/// [PickerService] using `image_picker` and `file_picker`.
///
/// Both packages copy the picked file into the app's temp or cache folder.
/// Those copies are plaintext, so they're flagged for deletion after import.
/// Files outside the app's own folders are never deleted.
class PlatformPickerService implements PickerService {
  /// Creates the service.
  PlatformPickerService({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  @override
  Future<List<ImportSource>> takePhoto() async {
    final photo = await _imagePicker.pickImage(source: ImageSource.camera);
    if (photo == null) return const [];
    return [await _fromXFile(photo)];
  }

  @override
  Future<List<ImportSource>> pickPhotos() async {
    final photos = await _imagePicker.pickMultipleMedia();
    return [for (final photo in photos) await _fromXFile(photo)];
  }

  @override
  Future<List<ImportSource>> pickFiles() async {
    final files = await FilePicker.pickFiles();
    final sources = <ImportSource>[];
    for (final file in files) {
      final path = file.path;
      if (path == null) continue;
      sources.add(
        ImportSource(
          path: path,
          name: file.name,
          kind: FileKind.document,
          deleteAfterImport: await isAppTemporaryFile(path),
        ),
      );
    }
    return sources;
  }

  @override
  Future<void> cleanUp() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } on Object catch (e) {
      developer.log('Picker cleanup failed', name: 'vault', error: e);
    }
  }

  Future<ImportSource> _fromXFile(XFile file) async => ImportSource(
    path: file.path,
    name: file.name,
    kind: FileKind.photo,
    mimeType: file.mimeType,
    deleteAfterImport: await isAppTemporaryFile(file.path),
  );
}

/// Whether [path] lies inside one of the app's own temp, cache or documents
/// folders, i.e. is a copy made by a picker and safe to delete.
Future<bool> isAppTemporaryFile(String path) async {
  final roots = <Directory>[
    await getTemporaryDirectory(),
    await getApplicationCacheDirectory(),
    await getApplicationDocumentsDirectory(),
  ];
  return isInsideAny(path, roots.map((d) => d.path));
}

/// Whether [path] is inside one of the [roots] folders.
bool isInsideAny(String path, Iterable<String> roots) {
  final normalized = File(path).absolute.path;
  for (final root in roots) {
    final prefix = root.endsWith('/') ? root : '$root/';
    if (normalized.startsWith(prefix) && !normalized.contains('/../')) {
      return true;
    }
  }
  return false;
}
