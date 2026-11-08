import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/vault_cubit.dart';
import '../note_editor_screen.dart';
import 'empty_hint.dart';
import 'note_tile.dart';

/// The Notes tab.
class NoteList extends StatelessWidget {
  /// Creates the tab.
  const NoteList({super.key});

  @override
  Widget build(BuildContext context) {
    final notes = context.select((VaultCubit c) => c.state.notes);
    if (notes.isEmpty) {
      return EmptyHint(text: AppLocalizations.of(context).notesEmpty);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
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
