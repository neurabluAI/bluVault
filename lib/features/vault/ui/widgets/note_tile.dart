import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../data/note.dart';

/// One row in the note list.
class NoteTile extends StatelessWidget {
  /// Creates a row for [note].
  const NoteTile({super.key, required this.note, required this.onTap});

  /// The note to show.
  final Note note;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final firstLine = note.body.trim().split('\n').first;
    return ListTile(
      title: Text(
        note.title.trim().isEmpty ? l10n.untitledNote : note.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: firstLine.isEmpty
          ? null
          : Text(firstLine, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        DateFormat.yMMMd(locale).format(note.updatedAt.toLocal()),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onTap: onTap,
    );
  }
}
