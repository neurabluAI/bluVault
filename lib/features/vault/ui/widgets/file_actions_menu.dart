import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/file_item.dart';
import '../../logic/vault_cubit.dart';
import 'secure_text_input.dart';

enum _Action { rename, move, delete }

/// The "⋮" menu of a file: rename, move between Photos and Files, delete.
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

  Future<void> _rename(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(text: item.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.fileRenameTitle),
        content: NoCopyShortcuts(
          child: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(hintText: l10n.fileNameHint),
            enableSuggestions: false,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            contextMenuBuilder: secureContextMenuBuilder,
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    final trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty || trimmed == item.name || !context.mounted) return;
    await context.read<VaultCubit>().updateFile(item, name: trimmed);
  }

  Future<void> _move(BuildContext context) async {
    final vault = context.read<VaultCubit>();
    final navigator = Navigator.of(context);
    await vault.updateFile(
      item,
      kind: item.kind == FileKind.photo ? FileKind.document : FileKind.photo,
    );
    if (closeWhenRemoved && item.kind == FileKind.photo) navigator.pop();
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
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
    if (confirmed != true || !context.mounted) return;
    final vault = context.read<VaultCubit>();
    if (closeWhenRemoved) Navigator.of(context).pop();
    await vault.delete(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<_Action>(
      onSelected: (action) => switch (action) {
        _Action.rename => _rename(context),
        _Action.move => _move(context),
        _Action.delete => _delete(context),
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _Action.rename, child: Text(l10n.fileRename)),
        PopupMenuItem(
          value: _Action.move,
          child: Text(
            item.kind == FileKind.photo
                ? l10n.fileMoveToFiles
                : l10n.fileMoveToPhotos,
          ),
        ),
        PopupMenuItem(value: _Action.delete, child: Text(l10n.fileDelete)),
      ],
    );
  }
}
