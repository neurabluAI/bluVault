import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/ui/widgets/auto_lock_scope.dart';
import '../data/note.dart';
import '../logic/vault_cubit.dart';
import 'widgets/folder_picker.dart';
import 'widgets/secure_text_input.dart';

/// Creates or edits a note. Changes are saved automatically.
class NoteEditorScreen extends StatefulWidget {
  /// Creates the editor. Pass `null` for a new note.
  const NoteEditorScreen({super.key, this.note, this.folderId});

  /// The note to edit, or `null` for a new one.
  final Note? note;

  /// Folder a new note is created in (`null` = top level).
  final String? folderId;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  static const Duration _saveDelay = Duration(milliseconds: 800);

  late final TextEditingController _title;
  late final TextEditingController _body;
  late final VaultCubit _vault;
  late final AppLifecycleListener _lifecycle;
  Note? _note;
  String _savedTitle = '';
  String _savedBody = '';
  Timer? _debounce;
  Future<void> _pendingSave = Future.value();
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
    _savedTitle = _note?.title ?? '';
    _savedBody = _note?.body ?? '';
    _title = TextEditingController(text: _savedTitle);
    _body = TextEditingController(text: _savedBody);
    _vault = context.read<VaultCubit>();
    // Save as soon as the app starts to leave the foreground, before the
    // auto-lock removes this screen.
    _lifecycle = AppLifecycleListener(onInactive: _flush);
  }

  void _onChanged(String _) {
    AutoLockScope.reportActivity(context);
    _debounce?.cancel();
    _debounce = Timer(_saveDelay, _flush);
  }

  /// Queues a save. Saves run one after another, so a new note is never
  /// created twice.
  void _flush() {
    _debounce?.cancel();
    _pendingSave = _pendingSave.then((_) => _saveNow());
  }

  Future<void> _saveNow() async {
    if (_deleted) return;
    final title = _title.text;
    final body = _body.text;
    if (title == _savedTitle && body == _savedBody) return;
    if (_note == null && title.trim().isEmpty && body.trim().isEmpty) return;
    try {
      _note = await _vault.saveNote(
        existing: _note,
        title: title,
        body: body,
        folderId: widget.folderId,
      );
      _savedTitle = title;
      _savedBody = body;
    } on Object catch (e) {
      // Happens when the vault locked before the save started.
      developer.log('Note not saved', name: 'vault', error: e);
    }
  }

  Future<void> _move() async {
    _flush();
    await _pendingSave;
    final note = _note;
    if (note == null || !mounted) return;
    // Use the latest stored version (saves update it).
    final current = _vault.state.items.whereType<Note>().firstWhere(
      (n) => n.id == note.id,
      orElse: () => note,
    );
    final choice = await showFolderPicker(context, current);
    if (choice == null) return;
    _note = await _vault.moveItem(current, choice.folderId) as Note;
  }

  Future<void> _confirmDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.noteDelete),
        content: Text(l10n.noteDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    _deleted = true;
    _debounce?.cancel();
    await _pendingSave;
    final id = _note?.id;
    if (id != null) await _vault.delete(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _flush();
    _lifecycle.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: l10n.moveToFolder,
            icon: const Icon(Icons.drive_file_move_outlined),
            onPressed: _move,
          ),
          IconButton(
            tooltip: l10n.noteDelete,
            icon: const Icon(Icons.delete_outline),
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: NoCopyShortcuts(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              TextField(
                controller: _title,
                onChanged: _onChanged,
                autofocus: widget.note == null,
                style: theme.textTheme.titleLarge,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: l10n.noteTitleHint,
                  border: InputBorder.none,
                ),
                // Keep the keyboard from learning vault text.
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                contextMenuBuilder: secureContextMenuBuilder,
              ),
              Expanded(
                child: TextField(
                  controller: _body,
                  onChanged: _onChanged,
                  expands: true,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textAlignVertical: TextAlignVertical.top,
                  decoration: InputDecoration(
                    hintText: l10n.noteBodyHint,
                    border: InputBorder.none,
                  ),
                  enableSuggestions: false,
                  autocorrect: false,
                  enableIMEPersonalizedLearning: false,
                  contextMenuBuilder: secureContextMenuBuilder,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
