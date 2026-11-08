import 'package:flutter/material.dart';

import '../../data/file_item.dart';

/// Icon for a file, based on its type.
class FileIcon extends StatelessWidget {
  /// Creates the icon for [item].
  const FileIcon({super.key, required this.item, this.size});

  /// The file.
  final FileItem item;

  /// Icon size.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final icon = item.isImage
        ? Icons.image_outlined
        : item.isPdf
        ? Icons.picture_as_pdf_outlined
        : item.isText
        ? Icons.description_outlined
        : item.mimeType.startsWith('video/')
        ? Icons.movie_outlined
        : item.mimeType.startsWith('audio/')
        ? Icons.audiotrack_outlined
        : Icons.insert_drive_file_outlined;
    return Icon(icon, size: size);
  }
}
