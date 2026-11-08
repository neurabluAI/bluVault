import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/vault_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/add_item_sheet.dart';
import 'widgets/folder_actions_menu.dart';
import 'widgets/section_content.dart';

/// The contents of one folder: subfolders first, then notes, photos or
/// files. New items added here go into this folder.
class FolderScreen extends StatelessWidget {
  /// Creates the screen for [folderId] in [section].
  const FolderScreen({
    super.key,
    required this.section,
    required this.folderId,
  });

  /// The section the folder belongs to.
  final VaultSection section;

  /// The folder to show.
  final String folderId;

  @override
  Widget build(BuildContext context) {
    final folder = context.select(
      (VaultCubit c) => c.state.folderById(folderId),
    );
    final path = context.select(
      (VaultCubit c) =>
          c.state.pathTo(folderId).map((f) => f.name).toList(growable: false),
    );
    if (folder == null) {
      // Deleted (e.g. from the computer) while open.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(folder.name, overflow: TextOverflow.ellipsis),
            if (path.length > 1)
              Text(
                path.take(path.length - 1).join(' › '),
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        actions: [FolderActionsMenu(folder: folder)],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            showAddItemSheet(context, section: section, folderId: folderId),
        child: const Icon(Icons.add),
      ),
      body: SectionContent(section: section, folderId: folderId),
    );
  }
}
