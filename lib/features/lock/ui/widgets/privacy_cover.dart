import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Covers the whole app with an opaque screen whenever it isn't in the
/// foreground, e.g. while the app switcher is open.
///
/// This is a second layer on top of the native protection (FLAG_SECURE on
/// Android, the cover view in `AppDelegate.swift` on iOS).
class PrivacyCover extends StatefulWidget {
  /// Creates the cover around [child].
  const PrivacyCover({super.key, required this.child});

  /// The app content.
  final Widget child;

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover> {
  late final AppLifecycleListener _lifecycle;
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        final covered = state != AppLifecycleState.resumed;
        if (covered != _covered) setState(() => _covered = covered);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        if (_covered)
          Positioned.fill(
            child: ColoredBox(
              color: colors.surface,
              child: Center(
                child: Icon(
                  Icons.lock_outline,
                  size: 64,
                  color: colors.primary,
                  semanticLabel: AppLocalizations.of(context).privacyCoverLabel,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
