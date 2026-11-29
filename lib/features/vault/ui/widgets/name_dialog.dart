import 'package:flutter/material.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/widgets/bv_dialog.dart';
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
  final controller = TextEditingController(text: initial);
  final name = await showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: BvColors.dialogScrim,
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: bvDialogTransition,
    pageBuilder: (context, _, _) => BvDialog(
      title: title,
      actionLabel: confirmLabel,
      onAction: () => Navigator.of(context).pop(controller.text),
      onCancel: () => Navigator.of(context).pop(),
      content: NoCopyShortcuts(
        child: SizedBox(
          height: 46,
          child: TextField(
            controller: controller,
            autofocus: true,
            style: TextStyle(fontSize: 16, color: context.bv.text),
            decoration: InputDecoration(hintText: hint),
            enableSuggestions: false,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            contextMenuBuilder: secureContextMenuBuilder,
            onSubmitted: (value) => Navigator.of(context).pop(value),
          ),
        ),
      ),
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
