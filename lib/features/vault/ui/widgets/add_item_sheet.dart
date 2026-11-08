import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../lock/ui/widgets/auto_lock_scope.dart';
import '../../data/picker_service.dart';
import '../../logic/vault_cubit.dart';
import '../note_editor_screen.dart';

enum _AddAction { note, takePhoto, choosePhotos, importFiles }

/// Shows the "add" menu and runs the chosen action.
///
/// [context] must be below the vault providers (not the sheet's context).
Future<void> showAddItemSheet(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final action = await showModalBottomSheet<_AddAction>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (action, icon, label) in [
            (_AddAction.note, Icons.edit_note, l10n.addNote),
            (
              _AddAction.takePhoto,
              Icons.photo_camera_outlined,
              l10n.addTakePhoto,
            ),
            (
              _AddAction.choosePhotos,
              Icons.photo_library_outlined,
              l10n.addChoosePhotos,
            ),
            (
              _AddAction.importFiles,
              Icons.upload_file_outlined,
              l10n.addImportFiles,
            ),
          ])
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

  if (action == _AddAction.note) {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const NoteEditorScreen()));
    return;
  }

  final picker = context.read<PickerService>();
  final vault = context.read<VaultCubit>();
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
  await vault.importFiles(sources);
  await picker.cleanUp();
  if (action != _AddAction.takePhoto) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.importOriginalHint)));
  }
}
