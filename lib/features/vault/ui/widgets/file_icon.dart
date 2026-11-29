import 'package:flutter/material.dart';

import '../../../../design/bv_icons.dart';
import '../../data/file_item.dart';

/// Icon path for a file, based on its type.
String fileIconPath(FileItem item) => item.isImage
    ? BvIcons.image
    : item.isPdf
    ? BvIcons.file
    : item.isText
    ? BvIcons.note
    : item.mimeType.startsWith('video/')
    ? BvIcons.video
    : item.mimeType.startsWith('audio/')
    ? BvIcons.audio
    : BvIcons.file;

/// Icon for a file, based on its type.
class FileIcon extends StatelessWidget {
  /// Creates the icon for [item].
  const FileIcon({super.key, required this.item, this.size, this.color});

  /// The file.
  final FileItem item;

  /// Icon size.
  final double? size;

  /// Colour override.
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      BvIcon(fileIconPath(item), size: size ?? 24, color: color);
}
