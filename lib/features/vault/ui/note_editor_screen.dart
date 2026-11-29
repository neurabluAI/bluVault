import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../lock/ui/widgets/auto_lock_scope.dart';
import '../data/note.dart';
import '../logic/vault_cubit.dart';
import '../../../design/bv_colors.dart';
import '../../../design/bv_layout.dart';
import '../../../design/bv_icons.dart';
import '../../../design/bv_text.dart';
import '../../../design/widgets/bv_action_sheet.dart';
import '../../../design/widgets/bv_dialog.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../design/widgets/bv_toast.dart';
import 'widgets/folder_picker.dart';
import 'widgets/name_dialog.dart';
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
    // Hide "Saved" while there are unsaved edits.
    if (_isSaved != _wasSaved) setState(() {});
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
      if (mounted) setState(() {});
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
    final confirmed = await showBvConfirm(
      context,
      title: l10n.noteDelete,
      body: l10n.noteDeleteConfirm,
      actionLabel: l10n.delete,
    );
    if (!confirmed || !mounted) return;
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

  Future<void> _duplicate() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    _flush();
    await _pendingSave;
    final note = _note;
    if (note == null) return;
    await _vault.copyItem(
      note,
      folderId: _vault.state.effectiveFolderId(note),
      name: copyName(
        note.title.trim().isEmpty ? l10n.untitledNote : note.title,
        l10n.copySuffix,
        keepExtension: false,
      ),
    );
    if (messenger != null) {
      showBvToastOn(messenger, l10n.toastDuplicated, kind: BvToastKind.success);
    }
  }

  Future<void> _openMenu() async {
    final l10n = AppLocalizations.of(context);
    final action = await showBvActionSheet<int>(
      context,
      title: _title.text.trim().isEmpty ? l10n.untitledNote : _title.text,
      actions: [
        BvSheetAction(value: 0, icon: BvIcons.move, label: l10n.moveToFolder),
        BvSheetAction(value: 1, icon: BvIcons.copy, label: l10n.duplicate),
        BvSheetAction(
          value: 2,
          icon: BvIcons.trash,
          label: l10n.noteDelete,
          destructive: true,
        ),
      ],
    );
    switch (action) {
      case 0:
        await _move();
      case 1:
        await _duplicate();
      case 2:
        await _confirmDelete();
    }
  }

  bool get _isSaved =>
      _note != null && _title.text == _savedTitle && _body.text == _savedBody;

  bool _wasSaved = false;

  InputDecoration _plain(String hint) => InputDecoration(
    hintText: hint,
    filled: false,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    contentPadding: EdgeInsets.zero,
    isCollapsed: true,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.bv;
    return Scaffold(
      appBar: BvNavBar(
        centerTitle: true,
        titleWidget: AnimatedOpacity(
          opacity: (_wasSaved = _isSaved) ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BvIcon(BvIcons.check, size: 15, color: c.success),
              const SizedBox(width: 4),
              Text(l10n.statusSaved, style: BvText.footnote(context)),
            ],
          ),
        ),
        actions: [
          BvIconButton(
            icon: BvIcons.more,
            tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
            onPressed: _openMenu,
          ),
        ],
      ),
      body: NoCopyShortcuts(
        child: Padding(
          padding: BvLayout.horizontal(
            context,
            BvLayout.editor,
            min: 20,
          ).copyWith(top: 8),
          child: Column(
            children: [
              TextField(
                controller: _title,
                onChanged: _onChanged,
                autofocus: widget.note == null,
                style: BvText.noteTitle(context),
                textInputAction: TextInputAction.next,
                maxLines: null,
                decoration: _plain(l10n.noteTitleHint),
                // Keep the keyboard from learning vault text.
                enableSuggestions: false,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                contextMenuBuilder: secureContextMenuBuilder,
              ),
              const SizedBox(height: 14),
              Expanded(
                child: TextField(
                  controller: _body,
                  onChanged: _onChanged,
                  expands: true,
                  maxLines: null,
                  keyboardType: TextInputType.multiline,
                  textAlignVertical: TextAlignVertical.top,
                  style: TextStyle(fontSize: 17, height: 1.5, color: c.text),
                  decoration: _plain(l10n.noteBodyHint),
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
