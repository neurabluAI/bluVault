import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_icons.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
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
    final tab = switch (section) {
      VaultSection.notes => l10n.tabNotes,
      VaultSection.photos => l10n.tabPhotos,
      VaultSection.files => l10n.tabFiles,
    };
    return Scaffold(
      appBar: BvNavBar(
        title: folder.name,
        subtitle: [tab, ...path].join(' › '),
        actions: [FolderActionsMenu(folder: folder, closeOnDelete: true)],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.addSheetTitle,
        onPressed: () =>
            showAddItemSheet(context, section: section, folderId: folderId),
        child: const BvIcon(BvIcons.plus, size: 28, color: Colors.white),
      ),
      body: SectionContent(section: section, folderId: folderId),
    );
  }
}
