import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';

/// 40×40 radius-10 `surface2` tile with a 21 px icon.
class BvIconTile extends StatelessWidget {
  /// Creates the tile.
  const BvIconTile(this.icon, {super.key, this.color});

  /// One of [BvIcons].
  final String icon;

  /// Icon colour (defaults to `primaryText`).
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: context.bv.surface2,
      borderRadius: BorderRadius.circular(10),
    ),
    alignment: Alignment.center,
    child: BvIcon(icon, size: 21, color: color ?? context.bv.primaryText),
  );
}
