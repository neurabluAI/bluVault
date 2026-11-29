import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';

/// Icon of a toast.
enum BvToastKind {
  /// Warning (amber).
  warning,

  /// Success (green).
  success,

  /// Information (cyan).
  info,
}

/// Shows a floating toast (snackbar) with an icon; dismisses after ~4 s.
void showBvToast(
  BuildContext context,
  String message, {
  BvToastKind kind = BvToastKind.info,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  showBvToastOn(messenger, message, kind: kind);
}

/// Like [showBvToast] for a messenger captured before an async gap.
void showBvToastOn(
  ScaffoldMessengerState messenger,
  String message, {
  BvToastKind kind = BvToastKind.info,
}) {
  final (icon, color) = switch (kind) {
    BvToastKind.warning => (BvIcons.warn, BvColors.toastWarning),
    BvToastKind.success => (BvIcons.check, BvColors.toastSuccess),
    BvToastKind.info => (BvIcons.info, BvColors.toastInfo),
  };
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: BvIcon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
