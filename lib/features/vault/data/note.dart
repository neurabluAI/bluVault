import 'package:equatable/equatable.dart';

/// A text note stored in the vault.
class Note extends Equatable {
  /// Creates a note.
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Restores a note serialised with [toJson].
  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  /// Random UUID, also the blob's file name.
  final String id;

  /// Title shown in the list. May be empty.
  final String title;

  /// Note text.
  final String body;

  /// When the note was created (UTC).
  final DateTime createdAt;

  /// When the note was last changed (UTC).
  final DateTime updatedAt;

  /// Whether the note has no title and no text.
  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  /// Returns a copy with the given fields replaced.
  Note copyWith({String? title, String? body, DateTime? updatedAt}) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  /// Serialises the note. This JSON is only ever stored encrypted.
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [id, title, body, createdAt, updatedAt];
}
