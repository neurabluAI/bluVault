import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Responsive widths: on phones content uses the full width with 16 pt
/// margins; on iPad it is centred at a readable width, while scrolling
/// still works across the whole screen.
abstract final class BvLayout {
  /// Lists, folders and the photo grid.
  static const double content = 820;

  /// Settings, network drive, legal texts.
  static const double readable = 680;

  /// Note editor text.
  static const double editor = 720;

  /// Horizontal padding that centres content of at most [maxWidth] on the
  /// current screen, never less than [min].
  static double side(BuildContext context, double maxWidth, {double min = 16}) {
    final width = MediaQuery.sizeOf(context).width;
    return math.max(min, (width - maxWidth) / 2);
  }

  /// Symmetric horizontal insets for [maxWidth].
  static EdgeInsets horizontal(
    BuildContext context,
    double maxWidth, {
    double min = 16,
  }) => EdgeInsets.symmetric(horizontal: side(context, maxWidth, min: min));
}

/// Centres [child] at most [maxWidth] wide (headers, pinned buttons).
class BvMaxWidth extends StatelessWidget {
  /// Creates the wrapper.
  const BvMaxWidth({super.key, required this.maxWidth, required this.child});

  /// Maximum width.
  final double maxWidth;

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}
