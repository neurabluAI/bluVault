import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../utils/format.dart';
import '../../data/file_item.dart';

/// "JPG · 2.4 MB" line under a viewer.
class FileDetails extends StatelessWidget {
  /// Creates the line for [item].
  const FileDetails({super.key, required this.item});

  /// The file.
  final FileItem item;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        AppLocalizations.of(context).fileDetails(
          typeLabel(item.mimeType, item.name),
          formatBytes(item.size, locale),
        ),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
