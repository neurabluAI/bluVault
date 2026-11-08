import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../utils/privacy_guard.dart';

/// Shows a warning when the user takes a screenshot (iOS can't block them).
class ScreenshotWarning extends StatefulWidget {
  /// Creates the listener around [child].
  const ScreenshotWarning({super.key, required this.child});

  /// The app content.
  final Widget child;

  @override
  State<ScreenshotWarning> createState() => _ScreenshotWarningState();
}

class _ScreenshotWarningState extends State<ScreenshotWarning> {
  StreamSubscription<void>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = PrivacyGuard.screenshotTaken.listen((_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).screenshotWarning)),
      );
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
