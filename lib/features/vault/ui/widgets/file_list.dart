import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../utils/format.dart';
import '../../logic/vault_cubit.dart';
import '../file_viewer_screen.dart';
import 'empty_hint.dart';
import 'file_icon.dart';

/// The Files tab.
class FileList extends StatelessWidget {
  /// Creates the tab.
  const FileList({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final files = context.select((VaultCubit c) => c.state.documents);
    if (files.isEmpty) return EmptyHint(text: l10n.filesEmpty);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return ListView(
      padding: const EdgeInsets.only(bottom: 88),
      children: [
        for (final file in files)
          ListTile(
            key: ValueKey(file.id),
            leading: FileIcon(item: file),
            title: Text(
              file.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              l10n.fileDetails(
                typeLabel(file.mimeType, file.name),
                formatBytes(file.size, locale),
              ),
            ),
            trailing: Text(
              DateFormat.yMMMd(locale).format(file.updatedAt.toLocal()),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FileViewerScreen(itemId: file.id),
              ),
            ),
          ),
      ],
    );
  }
}
