import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/folder_item.dart';
import '../../logic/vault_cubit.dart';
import '../folder_screen.dart';

/// A folder row: name and number of items; opens the folder.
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
    return ListTile(
      leading: const Icon(Icons.folder_outlined),
      title: Text(folder.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(AppLocalizations.of(context).folderItemCount(count)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              FolderScreen(section: folder.section, folderId: folder.id),
        ),
      ),
    );
  }
}
