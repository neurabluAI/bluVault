import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../bv_colors.dart';
import '../bv_text.dart';

/// Centred dialog card (max width 320, radius 22) with two equal buttons.
class BvDialog extends StatelessWidget {
  /// Creates the dialog.
  const BvDialog({
    super.key,
    required this.title,
    this.body,
    this.content,
    required this.actionLabel,
    required this.onAction,
    this.destructive = false,
    this.onCancel,
  });

  /// Title.
  final String title;

  /// Optional body text.
  final String? body;

  /// Optional custom content (e.g. a text field) below the body.
  final Widget? content;

  /// Label of the action button.
  final String actionLabel;

  /// Called by the action button.
  final VoidCallback onAction;

  /// Red action button.
  final bool destructive;

  /// Called by Cancel (defaults to popping `false`).
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final l10n = AppLocalizations.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: BvText.dialogTitle(context)),
              if (body != null) ...[
                const SizedBox(height: 8),
                Text(body!, style: BvText.callout(context, color: c.muted)),
              ],
              if (content != null) ...[const SizedBox(height: 14), content!],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: l10n.cancel,
                      background: c.surface2,
                      foreground: c.text,
                      onPressed:
                          onCancel ?? () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DialogButton(
                      label: actionLabel,
                      background: destructive
                          ? BvColors.destructiveFill
                          : c.primary,
                      foreground: Colors.white,
                      onPressed: onAction,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      minimumSize: const Size.fromHeight(46),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

/// Asks for confirmation; returns `true` when the action was chosen.
Future<bool> showBvConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String actionLabel,
  bool destructive = true,
}) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: BvColors.dialogScrim,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, _, _) => BvDialog(
      title: title,
      body: body,
      actionLabel: actionLabel,
      destructive: destructive,
      onAction: () => Navigator.of(context).pop(true),
    ),
    transitionBuilder: bvDialogTransition,
  );
  return result ?? false;
}

/// Dialog entrance: scale .94 → 1 and fade, 200 ms ease.
Widget bvDialogTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) {
  final curved = CurvedAnimation(parent: animation, curve: Curves.ease);
  return FadeTransition(
    opacity: curved,
    child: ScaleTransition(
      scale: Tween<double>(begin: .94, end: 1).animate(curved),
      child: child,
    ),
  );
}
