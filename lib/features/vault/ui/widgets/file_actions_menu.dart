import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/file_item.dart';
import '../../logic/vault_cubit.dart';
import 'folder_picker.dart';
import 'name_dialog.dart';

enum _Action { rename, moveFolder, moveSection, duplicate, delete }

/// The "⋮" menu of a file: rename, move to a folder, move between Photos
/// and Files, duplicate, delete.
class FileActionsMenu extends StatelessWidget {
  /// Creates the menu for [item].
  const FileActionsMenu({
    super.key,
    required this.item,
    required this.closeWhenRemoved,
  });

  /// The file the actions apply to.
  final FileItem item;

  /// Whether to close the screen when the file is deleted or moved out of
  /// it (single-file viewer, or the last photo in the pager).
  final bool closeWhenRemoved;

  Future<void> _run(BuildContext context, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final vault = context.read<VaultCubit>();
    final navigator = Navigator.of(context);
    switch (action) {
      case _Action.rename:
        final name = await showNameDialog(
          context,
          title: l10n.fileRenameTitle,
          confirmLabel: l10n.save,
          initial: item.name,
          hint: l10n.fileNameHint,
        );
        if (name != null && name != item.name) {
          await vault.updateFile(item, name: name);
        }
      case _Action.moveFolder:
        final choice = await showFolderPicker(context, item);
        if (choice == null) return;
        await vault.updateFile(item, folderId: choice.folderId);
        if (closeWhenRemoved && item.kind == FileKind.photo) navigator.pop();
      case _Action.moveSection:
        await vault.updateFile(
          item,
          kind: item.kind == FileKind.photo
              ? FileKind.document
              : FileKind.photo,
        );
        if (closeWhenRemoved && item.kind == FileKind.photo) navigator.pop();
      case _Action.duplicate:
        await vault.copyItem(
          item,
          folderId: vault.state.effectiveFolderId(item),
          name: copyName(item.name, l10n.copySuffix),
        );
      case _Action.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.fileDelete),
            content: Text(l10n.fileDeleteConfirm),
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
        if (confirmed != true) return;
        if (closeWhenRemoved) navigator.pop();
        await vault.delete(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<_Action>(
      onSelected: (action) => _run(context, action),
      itemBuilder: (context) => [
        PopupMenuItem(value: _Action.rename, child: Text(l10n.fileRename)),
        PopupMenuItem(
          value: _Action.moveFolder,
          child: Text(l10n.moveToFolder),
        ),
        PopupMenuItem(
          value: _Action.moveSection,
          child: Text(
            item.kind == FileKind.photo
                ? l10n.fileMoveToFiles
                : l10n.fileMoveToPhotos,
          ),
        ),
        PopupMenuItem(value: _Action.duplicate, child: Text(l10n.duplicate)),
        PopupMenuItem(value: _Action.delete, child: Text(l10n.fileDelete)),
      ],
    );
  }
}
