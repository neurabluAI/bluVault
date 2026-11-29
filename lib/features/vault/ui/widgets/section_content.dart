import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/bv_layout.dart';
import '../../../../design/bv_text.dart';
import '../../../../design/widgets/bv_group.dart';
import '../../../../design/widgets/bv_icon_tile.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../utils/format.dart';
import '../../data/file_item.dart';
import '../../data/note.dart';
import '../../data/vault_item.dart';
import '../../logic/vault_cubit.dart';
import '../file_viewer_screen.dart';
import '../note_editor_screen.dart';
import '../photo_viewer_screen.dart';
import 'empty_hint.dart';
import 'file_icon.dart';
import 'folder_tile.dart';
import 'note_tile.dart';

/// Content of a tab or folder: folders group first, then notes, the photo
/// grid or files.
class SectionContent extends StatelessWidget {
  /// Creates the content.
  const SectionContent({super.key, required this.section, this.folderId});

  /// Which section to show.
  final VaultSection section;

  /// Folder to show, or `null` for the top level.
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    final folders = context.select(
      (VaultCubit c) => c.state.foldersIn(section, folderId),
    );
    final items = context.select(
      (VaultCubit c) => c.state.itemsIn(section, folderId),
    );
    if (folders.isEmpty && items.isEmpty) {
      return EmptyHint(section: section, inFolder: folderId != null);
    }
    final bottom = 92 + MediaQuery.paddingOf(context).bottom;
    final side = BvLayout.side(context, BvLayout.content);
    return CustomScrollView(
      slivers: [
        if (folders.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 0, side, 12),
            sliver: SliverToBoxAdapter(
              child: BvGroup(
                children: [
                  for (final folder in folders)
                    FolderTile(key: ValueKey(folder.id), folder: folder),
                ],
              ),
            ),
          ),
        if (items.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.fromLTRB(side, 0, side, bottom),
            sliver: section == VaultSection.photos
                ? _PhotoGridSliver(
                    photos: items.cast<FileItem>(),
                    folderId: folderId,
                  )
                : SliverToBoxAdapter(
                    child: BvGroup(
                      children: [
                        for (final item in items)
                          section == VaultSection.notes
                              ? NoteTile(
                                  key: ValueKey(item.id),
                                  note: item as Note,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          NoteEditorScreen(note: item),
                                    ),
                                  ),
                                )
                              : FileRow(
                                  key: ValueKey(item.id),
                                  file: item as FileItem,
                                ),
                      ],
                    ),
                  ),
          )
        else
          SliverPadding(padding: EdgeInsets.only(bottom: bottom)),
      ],
    );
  }
}

/// A file row: type icon tile, name, "PDF · 2.4 MB", date.
class FileRow extends StatelessWidget {
  /// Creates the row for [file].
  const FileRow({super.key, required this.file});

  /// The file.
  final FileItem file;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FileViewerScreen(itemId: file.id),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            BvIconTile(fileIconPath(file)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BvText.rowTitle(context),
                  ),
                  Text(
                    l10n.fileDetails(
                      typeLabel(file.mimeType, file.name),
                      formatBytes(file.size, locale),
                    ),
                    style: BvText.footnote(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              DateFormat.yMMMd(locale).format(file.updatedAt.toLocal()),
              style: BvText.footnote(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoGridSliver extends StatelessWidget {
  const _PhotoGridSliver({required this.photos, required this.folderId});

  final List<FileItem> photos;
  final String? folderId;

  @override
  Widget build(BuildContext context) => SliverGrid.builder(
    // 3 columns on phones, more on iPad.
    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 150,
      mainAxisSpacing: 3,
      crossAxisSpacing: 3,
    ),
    itemCount: photos.length,
    itemBuilder: (context, index) => _PhotoTile(
      key: ValueKey(photos[index].id),
      photo: photos[index],
      folderId: folderId,
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({super.key, required this.photo, required this.folderId});

  final FileItem photo;
  final String? folderId;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final thumbnail = photo.thumbnail;
    return Semantics(
      button: true,
      label: photo.name,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PhotoViewerScreen(initialId: photo.id, folderId: folderId),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (thumbnail == null)
                ColoredBox(
                  color: c.surface2,
                  child: Center(
                    child: FileIcon(item: photo, size: 30, color: c.muted),
                  ),
                )
              else
                Image.memory(
                  thumbnail,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              if (photo.isMedia)
                Positioned(
                  left: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: BvColors.videoBadge,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const BvIcon(
                      BvIcons.play,
                      size: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
