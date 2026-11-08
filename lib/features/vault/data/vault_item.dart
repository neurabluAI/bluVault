import 'package:equatable/equatable.dart';

/// Anything stored in the vault: a [Note] or a [FileItem].
abstract class VaultItem extends Equatable {
  /// Creates an item.
  const VaultItem({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Random UUID, also the blob's file name.
  final String id;

  /// When the item was created (UTC).
  final DateTime createdAt;

  /// When the item was last changed (UTC).
  final DateTime updatedAt;

  /// Serialises the item. This JSON is only ever stored encrypted.
  Map<String, dynamic> toJson();
}
