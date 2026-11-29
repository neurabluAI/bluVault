import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';
import '../bv_text.dart';

/// 112 px blue disc with a steel ring and an icon.
class BvDisc extends StatelessWidget {
  /// Creates the disc.
  const BvDisc({super.key, required this.icon, this.size = 112});

  /// One of [BvIcons].
  final String icon;

  /// Diameter.
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: BvColors.discGradient,
      ),
      border: Border.all(color: BvColors.steel, width: 5),
    ),
    alignment: Alignment.center,
    child: BvIcon(icon, size: size * .39, color: BvColors.discIcon),
  );
}

/// Centred empty state: disc, title, body.
class BvEmptyState extends StatelessWidget {
  /// Creates the empty state.
  const BvEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  /// Disc icon.
  final String icon;

  /// Title.
  final String title;

  /// Body.
  final String body;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 56, 24, 120),
    child: Column(
      children: [
        BvDisc(icon: icon),
        const SizedBox(height: 22),
        Text(
          title,
          textAlign: TextAlign.center,
          style: BvText.title(
            context,
            weight: FontWeight.w700,
          ).copyWith(fontSize: 20),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: Text(
            body,
            textAlign: TextAlign.center,
            style: BvText.callout(context, color: context.bv.muted),
          ),
        ),
      ],
    ),
  );
}
