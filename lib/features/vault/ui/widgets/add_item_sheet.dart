import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../lock/ui/widgets/auto_lock_scope.dart';
import '../../data/picker_service.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';
import '../note_editor_screen.dart';
import 'name_dialog.dart';

enum _AddAction { note, takePhoto, choosePhotos, importFiles, folder }

/// Shows the "add" menu for [section] and runs the chosen action. New items
/// go into [folderId] (or the section's top level).
///
/// [context] must be below the vault providers (not the sheet's context).
Future<void> showAddItemSheet(
  BuildContext context, {
  required VaultSection section,
  String? folderId,
}) async {
  final l10n = AppLocalizations.of(context);
  final options = [
    if (section == VaultSection.notes)
      (_AddAction.note, Icons.edit_note, l10n.addNote),
    if (section == VaultSection.photos) ...[
      (_AddAction.takePhoto, Icons.photo_camera_outlined, l10n.addTakePhoto),
      (
        _AddAction.choosePhotos,
        Icons.photo_library_outlined,
        l10n.addChoosePhotos,
      ),
    ],
    if (section == VaultSection.files)
      (_AddAction.importFiles, Icons.upload_file_outlined, l10n.addImportFiles),
    (_AddAction.folder, Icons.create_new_folder_outlined, l10n.newFolder),
  ];
  final action = await showModalBottomSheet<_AddAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (action, icon, label) in options)
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.of(sheetContext).pop(action),
            ),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  final vault = context.read<VaultCubit>();

  switch (action) {
    case _AddAction.note:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NoteEditorScreen(folderId: folderId),
        ),
      );
      return;
    case _AddAction.folder:
      final name = await showNameDialog(
        context,
        title: l10n.newFolder,
        confirmLabel: l10n.folderCreate,
        hint: l10n.folderNameHint,
      );
      if (name != null) {
        await vault.createFolder(
          name: name,
          section: section,
          parentId: folderId,
        );
      }
      return;
    case _AddAction.takePhoto:
    case _AddAction.choosePhotos:
    case _AddAction.importFiles:
      break;
  }

  if (!context.mounted) return;
  final picker = context.read<PickerService>();
  final messenger = ScaffoldMessenger.of(context);
  List<ImportSource> sources;
  try {
    sources = await AutoLockScope.suspendWhile(context, () {
      return switch (action) {
        _AddAction.takePhoto => picker.takePhoto(),
        _AddAction.choosePhotos => picker.pickPhotos(),
        _ => picker.pickFiles(),
      };
    });
  } on Object catch (e) {
    developer.log('Picker failed', name: 'vault', error: e);
    messenger.showSnackBar(SnackBar(content: Text(l10n.pickerFailed)));
    return;
  }
  if (sources.isEmpty) return;
  await vault.importFiles(sources, folderId: folderId);
  await picker.cleanUp();
  if (action != _AddAction.takePhoto) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.importOriginalHint)));
  }
}
