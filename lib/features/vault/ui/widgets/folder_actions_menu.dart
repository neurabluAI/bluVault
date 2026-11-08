import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/folder_item.dart';
import '../../logic/vault_cubit.dart';
import 'folder_picker.dart';
import 'name_dialog.dart';

enum _Action { rename, move, duplicate, delete }

/// The "⋮" menu of a folder.
class FolderActionsMenu extends StatelessWidget {
  /// Creates the menu for [folder].
  const FolderActionsMenu({super.key, required this.folder});

  /// The folder.
  final FolderItem folder;

  Future<void> _run(BuildContext context, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final vault = context.read<VaultCubit>();
    switch (action) {
      case _Action.rename:
        final name = await showNameDialog(
          context,
          title: l10n.folderRename,
          confirmLabel: l10n.save,
          initial: folder.name,
          hint: l10n.folderNameHint,
        );
        if (name != null && name != folder.name) {
          await vault.renameFolder(folder, name);
        }
      case _Action.move:
        final choice = await showFolderPicker(context, folder);
        if (choice != null) await vault.moveItem(folder, choice.folderId);
      case _Action.duplicate:
        await vault.copyItem(
          folder,
          folderId: vault.state.effectiveFolderId(folder),
          name: copyName(folder.name, l10n.copySuffix, keepExtension: false),
        );
      case _Action.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.folderDelete),
            content: Text(l10n.folderDeleteConfirm),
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
        if (confirmed != true || !context.mounted) return;
        Navigator.of(context).pop();
        await vault.delete(folder.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<_Action>(
      onSelected: (action) => _run(context, action),
      itemBuilder: (context) => [
        PopupMenuItem(value: _Action.rename, child: Text(l10n.folderRename)),
        PopupMenuItem(value: _Action.move, child: Text(l10n.moveToFolder)),
        PopupMenuItem(value: _Action.duplicate, child: Text(l10n.duplicate)),
        PopupMenuItem(value: _Action.delete, child: Text(l10n.folderDelete)),
      ],
    );
  }
}
