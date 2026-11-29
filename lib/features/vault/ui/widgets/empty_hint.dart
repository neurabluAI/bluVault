import 'package:flutter/material.dart';

import '../../../../design/bv_icons.dart';
import '../../../../design/bv_text.dart';
import '../../../../design/widgets/bv_empty_state.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/vault_item.dart';

/// Empty state of a tab (disc, title, body) or, inside a folder, a single
/// line.
class EmptyHint extends StatelessWidget {
  /// Creates the hint for [section]; [inFolder] shows the one-line variant.
  const EmptyHint({super.key, required this.section, this.inFolder = false});

  /// Which tab.
  final VaultSection section;

  /// Inside a folder.
  final bool inFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (inFolder) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
        child: Text(
          l10n.folderEmpty,
          textAlign: TextAlign.center,
          style: BvText.callout(context),
        ),
      );
    }
    final (icon, title, body) = switch (section) {
      VaultSection.notes => (
        BvIcons.note,
        l10n.notesEmptyTitle,
        l10n.notesEmptyBody,
      ),
      VaultSection.photos => (
        BvIcons.image,
        l10n.photosEmptyTitle,
        l10n.photosEmptyBody,
      ),
      VaultSection.files => (
        BvIcons.file,
        l10n.filesEmptyTitle,
        l10n.filesEmptyBody,
      ),
    };
    return BvEmptyState(icon: icon, title: title, body: body);
  }
}
