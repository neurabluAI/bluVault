import 'package:flutter/material.dart';

import '../../data/vault_item.dart';
import 'file_list.dart';
import 'note_list.dart';
import 'photo_grid.dart';

/// The list for [section] inside [folderId] (or its top level).
class SectionContent extends StatelessWidget {
  /// Creates the list.
  const SectionContent({super.key, required this.section, this.folderId});

  /// Which section to show.
  final VaultSection section;

  /// Folder to show, or `null` for the top level.
  final String? folderId;

  @override
  Widget build(BuildContext context) => switch (section) {
    VaultSection.notes => NoteList(folderId: folderId),
    VaultSection.photos => PhotoGrid(folderId: folderId),
    VaultSection.files => FileList(folderId: folderId),
  };
}
