import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/note.dart';

/// One row in the note list: title + date, first line of the body.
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    note.title.trim().isEmpty ? l10n.untitledNote : note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BvText.rowTitle(context),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat.yMMMd(locale).format(note.updatedAt.toLocal()),
                  style: BvText.footnote(context),
                ),
              ],
            ),
            if (firstLine.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  firstLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.5, color: context.bv.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
