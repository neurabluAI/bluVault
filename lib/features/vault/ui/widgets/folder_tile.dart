import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/bv_text.dart';
import '../../../../design/widgets/bv_icon_tile.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/folder_item.dart';
import '../../logic/vault_cubit.dart';
import '../folder_screen.dart';
import 'folder_actions_menu.dart';

/// A folder row: cyan folder tile, name, item count, ••• menu.
class FolderTile extends StatelessWidget {
  /// Creates the row for [folder].
  const FolderTile({super.key, required this.folder});

  /// The folder.
  final FolderItem folder;

  @override
  Widget build(BuildContext context) {
    final count = context.select(
      (VaultCubit c) =>
          c.state.foldersIn(folder.section, folder.id).length +
          c.state.itemsIn(folder.section, folder.id).length,
    );
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              FolderScreen(section: folder.section, folderId: folder.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(
          children: [
            BvIconTile(BvIcons.folder, color: context.bv.secure),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BvText.rowTitle(context),
                  ),
                  Text(
                    AppLocalizations.of(context).folderItemCount(count),
                    style: BvText.footnote(context),
                  ),
                ],
              ),
            ),
            FolderActionsMenu(folder: folder),
          ],
        ),
      ),
    );
  }
}
