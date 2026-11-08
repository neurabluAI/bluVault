import 'package:equatable/equatable.dart';

/// The three areas of the vault. Every item and folder belongs to one.
enum VaultSection {
  /// Text notes.
  notes,

  /// Photos and videos.
  photos,

  /// Other files.
  files,
}

/// Marker for "leave this field unchanged" in `copyWith` methods whose
/// field can legitimately be set to `null`.
const Object unchanged = _Unchanged();

class _Unchanged {
  const _Unchanged();
}

/// Anything stored in the vault: a note, a file or a folder.
abstract class VaultItem extends Equatable {
  /// Creates an item.
  const VaultItem({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.folderId,
  });

  /// Random UUID, also the blob's file name.
  final String id;

  /// When the item was created (UTC).
  final DateTime createdAt;

  /// When the item was last changed (UTC).
  final DateTime updatedAt;

  /// Folder the item is in, or `null` for the top level of its section.
  /// For folders this is the parent folder.
  final String? folderId;

  /// The section the item belongs to.
  VaultSection get section;

  /// Name shown in lists and on the network drive.
  String get displayName;

  /// Serialises the item. This JSON is only ever stored encrypted.
  Map<String, dynamic> toJson();
}
