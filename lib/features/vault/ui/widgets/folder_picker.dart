import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/bv_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/folder_item.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';

/// Lets the user pick the folder to move [item] into. Returns the chosen
/// folder id (`folderId: null` = top level), or `null` if cancelled.
Future<({String? folderId})?> showFolderPicker(
  BuildContext context,
  VaultItem item,
) {
  final l10n = AppLocalizations.of(context);
  final vault = context.read<VaultCubit>();
  final state = vault.state;
  final current = state.effectiveFolderId(item);

  // Flatten the folder tree of the item's section, depth first.
  final rows = <(FolderItem, int)>[];
  void walk(String? parentId, int depth) {
    for (final folder in state.foldersIn(item.section, parentId)) {
      if (!vault.canMove(item, folder.id)) continue; // itself / its children
      rows.add((folder, depth));
      walk(folder.id, depth + 1);
    }
  }

  walk(null, 0);

  return showModalBottomSheet<({String? folderId})>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final c = context.bv;
      Widget row({
        required String label,
        required String icon,
        required bool enabled,
        required VoidCallback onTap,
        double indent = 0,
      }) => InkWell(
        onTap: enabled ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16 + indent, 10, 16, 10),
            child: Row(
              children: [
                BvIcon(icon, size: 22, color: enabled ? c.secure : c.muted),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BvText.body(
                      context,
                      color: enabled ? c.text : c.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 4, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.moveToFolder,
                        style: BvText.dialogTitle(context),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancel),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    row(
                      label: l10n.moveTopLevel,
                      icon: BvIcons.folder,
                      enabled: current != null,
                      onTap: () => Navigator.of(context).pop((folderId: null)),
                    ),
                    for (final (folder, depth) in rows)
                      row(
                        label: folder.name,
                        icon: BvIcons.folder,
                        indent: 22.0 * (depth + 1),
                        enabled: folder.id != current,
                        onTap: () =>
                            Navigator.of(context).pop((folderId: folder.id)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
