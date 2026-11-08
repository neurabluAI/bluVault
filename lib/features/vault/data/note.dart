import 'vault_item.dart';

/// A text note stored in the vault.
class Note extends VaultItem {
  /// Creates a note.
  const Note({
    required super.id,
    required this.title,
    required this.body,
    required super.createdAt,
    required super.updatedAt,
    super.folderId,
  });

  /// Restores a note serialised with [toJson].
  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    folderId: json['folderId'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  /// Value of the `type` field in the serialised form.
  static const String type = 'note';

  /// Title shown in the list. May be empty.
  final String title;

  /// Note text.
  final String body;

  @override
  VaultSection get section => VaultSection.notes;

  @override
  String get displayName => title;

  /// Whether the note has no title and no text.
  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  /// Returns a copy with the given fields replaced.
  Note copyWith({
    String? title,
    String? body,
    Object? folderId = unchanged,
    DateTime? updatedAt,
  }) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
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
    'title': title,
    'body': body,
    if (folderId != null) 'folderId': folderId,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [id, title, body, folderId, createdAt, updatedAt];
}
