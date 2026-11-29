import 'package:flutter/material.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_icons.dart';
import '../../../../design/widgets/bv_app_icon.dart';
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
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: widget.child),
      if (_covered) const Positioned.fill(child: PrivacyCoverView()),
    ],
  );
}

/// The cover itself: navy gradient, glowing app icon, "Content hidden".
/// Identical in light and dark mode.
class PrivacyCoverView extends StatelessWidget {
  /// Creates the view.
  const PrivacyCoverView({super.key});

  @override
  Widget build(BuildContext context) => Material(
    // The cover sits above the app's screens, where no default text style
    // exists yet; Material provides one.
    type: MaterialType.transparency,
    child: _content(context),
  );

  Widget _content(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [BvColors.coverTop, BvColors.coverBottom],
      ),
    ),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const BvAppIcon(size: 96, glow: true),
          const SizedBox(height: 26),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BvIcon(BvIcons.lock, size: 18, color: BvColors.cyan),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context).privacyCoverLabel,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFDCE4FA),
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
