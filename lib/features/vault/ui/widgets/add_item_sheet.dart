import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/bv_icons.dart';
import '../../../../design/widgets/bv_action_sheet.dart';
import '../../../../design/widgets/bv_toast.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../lock/ui/widgets/auto_lock_scope.dart';
import '../../data/picker_service.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';
import '../note_editor_screen.dart';
import 'name_dialog.dart';

enum _AddAction { note, takePhoto, choosePhotos, importFiles, folder }

/// Shows the "Add" sheet for [section] and runs the chosen action. New
/// items go into [folderId] (or the section's top level).
///
/// [context] must be below the vault providers (not the sheet's context).
Future<void> showAddItemSheet(
  BuildContext context, {
  required VaultSection section,
  String? folderId,
}) async {
  final l10n = AppLocalizations.of(context);
  final action = await showBvActionSheet<_AddAction>(
    context,
    title: l10n.addSheetTitle,
    actions: [
      if (section == VaultSection.notes)
        BvSheetAction(
          value: _AddAction.note,
          icon: BvIcons.note,
          label: l10n.addNote,
        ),
      if (section == VaultSection.photos) ...[
        BvSheetAction(
          value: _AddAction.takePhoto,
          icon: BvIcons.camera,
          label: l10n.addTakePhoto,
        ),
        BvSheetAction(
          value: _AddAction.choosePhotos,
          icon: BvIcons.image,
          label: l10n.addChoosePhotos,
        ),
      ],
      if (section == VaultSection.files)
        BvSheetAction(
          value: _AddAction.importFiles,
          icon: BvIcons.file,
          label: l10n.addImportFiles,
        ),
      BvSheetAction(
        value: _AddAction.folder,
        icon: BvIcons.folder,
        label: l10n.newFolder,
      ),
    ],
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
    showBvToastOn(messenger, l10n.pickerFailed, kind: BvToastKind.warning);
    return;
  }
  if (sources.isEmpty) return;
  await vault.importFiles(sources, folderId: folderId);
  await picker.cleanUp();
  if (action != _AddAction.takePhoto) {
    showBvToastOn(messenger, l10n.importOriginalHint);
  }
}
