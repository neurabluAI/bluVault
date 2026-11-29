import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/bv_icons.dart';
import '../../../../design/widgets/bv_action_sheet.dart';
import '../../../../design/widgets/bv_dialog.dart';
import '../../../../design/widgets/bv_nav_bar.dart';
import '../../../../design/widgets/bv_toast.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/folder_item.dart';
import '../../logic/vault_cubit.dart';
import 'folder_picker.dart';
import 'name_dialog.dart';

enum _Action { rename, move, duplicate, delete }

/// Opens the folder menu (rename, move, duplicate, delete) for [folder].
/// [closeOnDelete] pops the current screen when the folder is deleted
/// (folder screen).
Future<void> showFolderActions(
  BuildContext context,
  FolderItem folder, {
  bool closeOnDelete = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final vault = context.read<VaultCubit>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final action = await showBvActionSheet<_Action>(
    context,
    title: folder.name,
    actions: [
      BvSheetAction(
        value: _Action.rename,
        icon: BvIcons.edit,
        label: l10n.folderRename,
      ),
      BvSheetAction(
        value: _Action.move,
        icon: BvIcons.move,
        label: l10n.moveToFolder,
      ),
      BvSheetAction(
        value: _Action.duplicate,
        icon: BvIcons.copy,
        label: l10n.duplicate,
      ),
      BvSheetAction(
        value: _Action.delete,
        icon: BvIcons.trash,
        label: l10n.folderDelete,
        destructive: true,
      ),
    ],
  );
  if (action == null || !context.mounted) return;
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
      if (choice == null) return;
      await vault.moveItem(folder, choice.folderId);
      if (messenger != null) {
        showBvToastOn(messenger, l10n.toastMoved, kind: BvToastKind.success);
      }
    case _Action.duplicate:
      await vault.copyItem(
        folder,
        folderId: vault.state.effectiveFolderId(folder),
        name: copyName(folder.name, l10n.copySuffix, keepExtension: false),
      );
      if (messenger != null) {
        showBvToastOn(
          messenger,
          l10n.toastDuplicated,
          kind: BvToastKind.success,
        );
      }
    case _Action.delete:
      final confirmed = await showBvConfirm(
        context,
        title: l10n.folderDelete,
        body: l10n.folderDeleteConfirm,
        actionLabel: l10n.delete,
      );
      if (!confirmed || !context.mounted) return;
      if (closeOnDelete) Navigator.of(context).pop();
      await vault.delete(folder.id);
  }
}

/// "•••" button that opens [showFolderActions].
class FolderActionsMenu extends StatelessWidget {
  /// Creates the button for [folder].
  const FolderActionsMenu({
    super.key,
    required this.folder,
    this.closeOnDelete = false,
  });

  /// The folder.
  final FolderItem folder;

  /// Pop the current screen on delete.
  final bool closeOnDelete;

  @override
  Widget build(BuildContext context) => BvIconButton(
    icon: BvIcons.more,
    tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
    onPressed: () =>
        showFolderActions(context, folder, closeOnDelete: closeOnDelete),
  );
}
