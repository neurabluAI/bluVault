import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../design/bv_colors.dart';
import '../../../design/widgets/bv_nav_bar.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../utils/format.dart';
import '../data/file_item.dart';
import '../logic/vault_cubit.dart';
import 'widgets/file_actions_menu.dart';
import 'widgets/file_content.dart';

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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final c = context.bv;
    return Scaffold(
      backgroundColor: c.surface2,
      appBar: BvNavBar(
        centerTitle: true,
        background: c.surface2,
        title: item.name,
        subtitle: AppLocalizations.of(context).fileDetails(
          typeLabel(item.mimeType, item.name),
          formatBytes(item.size, locale),
        ),
        actions: [FileActionsMenu(item: item, closeWhenRemoved: true)],
      ),
      body: FileContent(key: ValueKey(item.id), item: item),
    );
  }
}
