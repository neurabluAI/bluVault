import 'vault_item.dart';

/// A folder inside one section of the vault. Folders can be nested; the
/// parent is [folderId].
class FolderItem extends VaultItem {
  /// Creates a folder.
  const FolderItem({
    required super.id,
    required this.name,
    required this.section,
    required super.createdAt,
    required super.updatedAt,
    super.folderId,
  });

  /// Restores a folder serialised with [toJson].
  factory FolderItem.fromJson(Map<String, dynamic> json) => FolderItem(
    id: json['id'] as String,
    name: json['name'] as String,
    section: VaultSection.values.byName(json['section'] as String),
    folderId: json['folderId'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  /// Value of the `type` field in the serialised form.
  static const String type = 'folder';

  /// Folder name.
  final String name;

  @override
  final VaultSection section;

  @override
  String get displayName => name;

  /// Returns a copy with the given fields replaced. Pass `null` as
  /// [folderId] to move the folder to the top level.
  FolderItem copyWith({
    String? name,
    Object? folderId = unchanged,
    DateTime? updatedAt,
  }) => FolderItem(
    id: id,
    name: name ?? this.name,
    section: section,
    folderId: identical(folderId, unchanged)
        ? this.folderId
        : folderId as String?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'id': id,
    'name': name,
    'section': section.name,
    if (folderId != null) 'folderId': folderId,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    id,
    name,
    section,
    folderId,
    createdAt,
    updatedAt,
  ];
}
