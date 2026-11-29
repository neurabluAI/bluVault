import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_text.dart';

/// iOS inset-grouped list card: one rounded `surface` container, rows
/// separated by 1 px dividers (none after the last row).
class BvGroup extends StatelessWidget {
  /// Creates the group.
  const BvGroup({super.key, required this.children, this.margin});

  /// The rows.
  final List<Widget> children;

  /// Outer margin.
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(Divider(height: 1, thickness: 1, color: c.border));
      rows.add(children[i]);
    }
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // Rows span the full card width (left-aligned, fully tappable).
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }
}

/// Muted 13/600 header above a group.
class BvSectionHeader extends StatelessWidget {
  /// Creates the header.
  const BvSectionHeader(this.text, {super.key});

  /// Header text.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 24, 14, 8),
    child: Text(text, style: BvText.sectionHeader(context)),
  );
}
