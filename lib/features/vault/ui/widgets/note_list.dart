import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';
import '../note_editor_screen.dart';
import 'empty_hint.dart';
import 'folder_tile.dart';
import 'note_tile.dart';

/// Folders and notes in [folderId] (or the top level).
class NoteList extends StatelessWidget {
  /// Creates the list.
  const NoteList({super.key, this.folderId});

  /// Folder to show, or `null` for the top level.
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = context.select(
      (VaultCubit c) => c.state.foldersIn(VaultSection.notes, folderId),
    );
    final notes = context.select((VaultCubit c) => c.state.notesIn(folderId));
    if (folders.isEmpty && notes.isEmpty) {
      return EmptyHint(
        text: folderId == null ? l10n.notesEmpty : l10n.folderEmpty,
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        for (final folder in folders)
          FolderTile(key: ValueKey(folder.id), folder: folder),
        for (final note in notes)
          NoteTile(
            key: ValueKey(note.id),
            note: note,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NoteEditorScreen(note: note),
              ),
            ),
          ),
      ],
    );
  }
}
