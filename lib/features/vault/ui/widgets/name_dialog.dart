import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import 'secure_text_input.dart';

/// Asks for a name (new folder, rename). Returns the trimmed name, or
/// `null` if cancelled or left empty.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initial = '',
  String? hint,
}) async {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: initial);
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: NoCopyShortcuts(
        child: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
          enableSuggestions: false,
          autocorrect: false,
          enableIMEPersonalizedLearning: false,
          contextMenuBuilder: secureContextMenuBuilder,
          onSubmitted: (value) => Navigator.of(context).pop(value),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  controller.dispose();
  final trimmed = name?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Name for a duplicate: "Report.pdf" → "Report copy.pdf",
/// "Taxes" → "Taxes copy".
String copyName(String name, String suffix, {bool keepExtension = true}) {
  final dot = keepExtension ? name.lastIndexOf('.') : -1;
  if (dot <= 0) return '$name $suffix';
  return '${name.substring(0, dot)} $suffix${name.substring(dot)}';
}
