import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/logic/lock_cubit.dart';
import '../../settings/ui/settings_screen.dart';
import '../data/note.dart';
import '../logic/notes_cubit.dart';
import 'note_editor_screen.dart';
import 'widgets/note_tile.dart';

/// The list of notes in the unlocked vault.
class VaultHomeScreen extends StatelessWidget {
  /// Creates the screen.
  const VaultHomeScreen({super.key});

  void _openEditor(BuildContext context, Note? note) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => NoteEditorScreen(note: note)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notesTitle),
        actions: [
          IconButton(
            tooltip: l10n.lockNow,
            icon: const Icon(Icons.lock_outline),
            onPressed: context.read<LockCubit>().lock,
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.newNote,
        onPressed: () => _openEditor(context, null),
        child: const Icon(Icons.add),
      ),
      body: BlocBuilder<NotesCubit, NotesState>(
        builder: (context, state) {
          if (state.status == NotesStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          final warning = state.unreadable == 0
              ? null
              : ListTile(
                  leading: Icon(
                    Icons.warning_amber,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(l10n.notesUnreadable(state.unreadable)),
                );
          if (state.notes.isEmpty) {
            return Column(
              children: [
                ?warning,
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.notesEmpty, textAlign: TextAlign.center),
                    ),
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              ?warning,
              for (final note in state.notes)
                NoteTile(
                  key: ValueKey(note.id),
                  note: note,
                  onTap: () => _openEditor(context, note),
                ),
            ],
          );
        },
      ),
    );
  }
}
