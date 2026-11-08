import 'dart:convert';
import 'dart:typed_data';

import 'vault_item.dart';

/// Where a file is shown in the app.
enum FileKind {
  /// Shown in the photo grid.
  photo,

  /// Shown in the file list.
  document,
}

/// A photo or document stored in the vault.
///
/// The content is stored separately as encrypted chunks of [chunkSize]
/// bytes; this object only holds the metadata.
class FileItem extends VaultItem {
  /// Creates a file item.
  const FileItem({
    required super.id,
    required this.name,
    required this.mimeType,
    required this.size,
    required this.kind,
    required this.chunkSize,
    required this.chunkCount,
    required super.createdAt,
    required super.updatedAt,
    super.folderId,
    this.thumbnail,
  });

  /// Restores an item serialised with [toJson].
  factory FileItem.fromJson(Map<String, dynamic> json) => FileItem(
    id: json['id'] as String,
    name: json['name'] as String,
    mimeType: json['mimeType'] as String,
    size: json['size'] as int,
    kind: FileKind.values.byName(json['kind'] as String),
    chunkSize: json['chunkSize'] as int,
    chunkCount: json['chunkCount'] as int,
    folderId: json['folderId'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    thumbnail: json['thumb'] == null
        ? null
        : base64Decode(json['thumb'] as String),
  );

  /// Value of the `type` field in the serialised form.
  static const String type = 'file';

  /// File name including extension.
  final String name;

  /// MIME type, e.g. `image/jpeg`.
  final String mimeType;

  /// Size of the content in bytes.
  final int size;

  /// Photo or document.
  final FileKind kind;

  /// Plaintext bytes per content chunk.
  final int chunkSize;

  /// Number of content chunks.
  final int chunkCount;

  /// Small PNG preview for photos, if one could be made.
  final Uint8List? thumbnail;

  @override
  VaultSection get section =>
      kind == FileKind.photo ? VaultSection.photos : VaultSection.files;

  @override
  String get displayName => name;

  /// Whether the content is a video or audio file the app can play.
  bool get isMedia =>
      mimeType.startsWith('video/') || mimeType.startsWith('audio/');

  /// Whether the content is a video.
  bool get isVideo => mimeType.startsWith('video/');

  /// Whether the content is an image the app can show.
  bool get isImage => mimeType.startsWith('image/');

  /// Whether the content is a PDF.
  bool get isPdf => mimeType == 'application/pdf';

  /// Whether the content is plain text the app can show.
  bool get isText =>
      mimeType.startsWith('text/') ||
      const {'application/json', 'application/xml'}.contains(mimeType);

  /// Returns a copy with the given fields replaced.
  FileItem copyWith({
    String? name,
    FileKind? kind,
    DateTime? updatedAt,
    Uint8List? thumbnail,
    Object? folderId = unchanged,
  }) => FileItem(
    id: id,
    name: name ?? this.name,
    mimeType: mimeType,
    size: size,
    kind: kind ?? this.kind,
    chunkSize: chunkSize,
    chunkCount: chunkCount,
    folderId: identical(folderId, unchanged)
        ? this.folderId
        : folderId as String?,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    thumbnail: thumbnail ?? this.thumbnail,
  );

  @override
  Map<String, dynamic> toJson() => {
    'type': type,
    'id': id,
    'name': name,
    'mimeType': mimeType,
    'size': size,
    'kind': kind.name,
    'chunkSize': chunkSize,
    'chunkCount': chunkCount,
    if (folderId != null) 'folderId': folderId,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    if (thumbnail != null) 'thumb': base64Encode(thumbnail!),
  };

  @override
  List<Object?> get props => [
    id,
    name,
    mimeType,
    size,
    kind,
    chunkSize,
    chunkCount,
    folderId,
    createdAt,
    updatedAt,
    thumbnail,
  ];
}
