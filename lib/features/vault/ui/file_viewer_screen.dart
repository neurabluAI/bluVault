import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/file_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/file_actions_menu.dart';
import 'widgets/file_content.dart';
import 'widgets/file_details.dart';

/// Shows a single file (documents). Photos use `PhotoViewerScreen`, which
/// adds swiping between photos.
class FileViewerScreen extends StatelessWidget {
  /// Creates the viewer for the item with [itemId].
  const FileViewerScreen({super.key, required this.itemId});

  /// Id of the file item.
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final item = context.select(
      (VaultCubit c) => c.state.items
          .whereType<FileItem>()
          .where((i) => i.id == itemId)
          .firstOrNull,
    );
    if (item == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(
        title: Text(item.name, overflow: TextOverflow.ellipsis),
        actions: [FileActionsMenu(item: item, closeWhenRemoved: true)],
      ),
      body: Column(
        children: [
          Expanded(
            child: FileContent(key: ValueKey(item.id), item: item),
          ),
          FileDetails(item: item),
        ],
      ),
    );
  }
}
