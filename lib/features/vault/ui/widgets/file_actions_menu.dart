import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/bv_icons.dart';
import '../../../../design/widgets/bv_action_sheet.dart';
import '../../../../design/widgets/bv_dialog.dart';
import '../../../../design/widgets/bv_nav_bar.dart';
import '../../../../design/widgets/bv_toast.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/file_item.dart';
import '../../logic/vault_cubit.dart';
import 'folder_picker.dart';
import 'name_dialog.dart';

enum _Action { rename, moveFolder, moveSection, duplicate, delete }

/// The "•••" menu of a file or photo: rename, move to a folder, move
/// between Photos and Files, duplicate, delete — as a bottom sheet.
class FileActionsMenu extends StatelessWidget {
  /// Creates the menu for [item].
  const FileActionsMenu({
    super.key,
    required this.item,
    required this.closeWhenRemoved,
    this.color,
  });

  /// The file the actions apply to.
  final FileItem item;

  /// Whether to close the screen when the file is deleted or moved out of
  /// it (single-file viewer, or the last photo in the pager).
  final bool closeWhenRemoved;

  /// Icon colour override (white in the photo viewer).
  final Color? color;

  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final vault = context.read<VaultCubit>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final isPhoto = item.kind == FileKind.photo;
    final (deleteLabel, deleteConfirm) = !isPhoto
        ? (l10n.fileDelete, l10n.fileDeleteConfirm)
        : item.isVideo
        ? (l10n.videoDelete, l10n.videoDeleteConfirm)
        : (l10n.photoDelete, l10n.photoDeleteConfirm);

    final action = await showBvActionSheet<_Action>(
      context,
      title: item.name,
      actions: [
        BvSheetAction(
          value: _Action.rename,
          icon: BvIcons.edit,
          label: l10n.fileRename,
        ),
        BvSheetAction(
          value: _Action.moveFolder,
          icon: BvIcons.move,
          label: l10n.moveToFolder,
        ),
        BvSheetAction(
          value: _Action.moveSection,
          icon: isPhoto ? BvIcons.file : BvIcons.image,
          label: isPhoto ? l10n.fileMoveToFiles : l10n.fileMoveToPhotos,
        ),
        BvSheetAction(
          value: _Action.duplicate,
          icon: BvIcons.copy,
          label: l10n.duplicate,
        ),
        BvSheetAction(
          value: _Action.delete,
          icon: BvIcons.trash,
          label: deleteLabel,
          destructive: true,
        ),
      ],
    );
    if (action == null || !context.mounted) return;
    void toast(String text) {
      if (messenger != null) {
        showBvToastOn(messenger, text, kind: BvToastKind.success);
      }
    }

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
        if (closeWhenRemoved && isPhoto) navigator.pop();
        toast(l10n.toastMoved);
      case _Action.moveSection:
        await vault.updateFile(
          item,
          kind: isPhoto ? FileKind.document : FileKind.photo,
        );
        if (closeWhenRemoved && isPhoto) navigator.pop();
        toast(l10n.toastMoved);
      case _Action.duplicate:
        await vault.copyItem(
          item,
          folderId: vault.state.effectiveFolderId(item),
          name: copyName(item.name, l10n.copySuffix),
        );
        toast(l10n.toastDuplicated);
      case _Action.delete:
        final confirmed = await showBvConfirm(
          context,
          title: deleteLabel,
          body: deleteConfirm,
          actionLabel: l10n.delete,
        );
        if (!confirmed) return;
        if (closeWhenRemoved) navigator.pop();
        await vault.delete(item.id);
    }
  }

  @override
  Widget build(BuildContext context) => BvIconButton(
    icon: BvIcons.more,
    color: color,
    tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
    onPressed: () => _open(context),
  );
}
