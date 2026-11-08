import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/file_item.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';
import '../photo_viewer_screen.dart';
import 'empty_hint.dart';
import 'file_icon.dart';
import 'folder_tile.dart';

/// Folders (albums) and a grid of encrypted thumbnails in [folderId].
class PhotoGrid extends StatelessWidget {
  /// Creates the grid.
  const PhotoGrid({super.key, this.folderId});

  /// Folder to show, or `null` for the top level.
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = context.select(
      (VaultCubit c) => c.state.foldersIn(VaultSection.photos, folderId),
    );
    final photos = context.select((VaultCubit c) => c.state.photosIn(folderId));
    if (folders.isEmpty && photos.isEmpty) {
      return EmptyHint(
        text: folderId == null ? l10n.photosEmpty : l10n.folderEmpty,
      );
    }
    return CustomScrollView(
      slivers: [
        SliverList.list(
          children: [
            for (final folder in folders)
              FolderTile(key: ValueKey(folder.id), folder: folder),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 88),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 140,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
            ),
            itemCount: photos.length,
            itemBuilder: (context, index) => _PhotoTile(
              key: ValueKey(photos[index].id),
              photo: photos[index],
              folderId: folderId,
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.photo, required this.folderId});

  final FileItem photo;
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final thumbnail = photo.thumbnail;
    return Semantics(
      button: true,
      label: photo.name,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PhotoViewerScreen(initialId: photo.id, folderId: folderId),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnail == null)
              ColoredBox(
                color: colors.surfaceContainerHighest,
                child: Center(child: FileIcon(item: photo, size: 32)),
              )
            else
              Image.memory(thumbnail, fit: BoxFit.cover, gaplessPlayback: true),
            if (photo.isMedia)
              const Positioned(
                right: 4,
                bottom: 4,
                child: Icon(
                  Icons.play_circle_fill,
                  color: Colors.white,
                  shadows: [Shadow(blurRadius: 4)],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
