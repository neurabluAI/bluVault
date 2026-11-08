import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../logic/vault_cubit.dart';
import '../photo_viewer_screen.dart';
import 'empty_hint.dart';
import 'file_icon.dart';

/// The Photos tab: a grid of encrypted thumbnails.
class PhotoGrid extends StatelessWidget {
  /// Creates the tab.
  const PhotoGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final photos = context.select((VaultCubit c) => c.state.photos);
    if (photos.isEmpty) {
      return EmptyHint(text: AppLocalizations.of(context).photosEmpty);
    }
    final colors = Theme.of(context).colorScheme;
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 88),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 140,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        final photo = photos[index];
        final thumbnail = photo.thumbnail;
        return Semantics(
          button: true,
          label: photo.name,
          child: InkWell(
            key: ValueKey(photo.id),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PhotoViewerScreen(initialId: photo.id),
              ),
            ),
            child: thumbnail == null
                ? ColoredBox(
                    color: colors.surfaceContainerHighest,
                    child: Center(child: FileIcon(item: photo, size: 32)),
                  )
                : Image.memory(
                    thumbnail,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
          ),
        );
      },
    );
  }
}
