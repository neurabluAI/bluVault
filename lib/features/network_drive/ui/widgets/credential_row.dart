import 'package:flutter/material.dart';

import '../../../../design/bv_colors.dart';
import '../../../../design/bv_text.dart';

/// Label (12.5 muted) above a monospace value to type on the computer.
/// The value is plain text: not selectable, no copy affordance.
class CredentialRow extends StatelessWidget {
  /// Creates the row.
  const CredentialRow({
    super.key,
    required this.label,
    required this.value,
    this.style,
    this.wrap = true,
  });

  /// What the value is.
  final String label;

  /// The value.
  final String value;

  /// Value style (defaults to mono 19/600).
  final TextStyle? style;

  /// Whether the value may wrap (the password never wraps).
  final bool wrap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(fontSize: 12.5, color: context.bv.muted)),
      const SizedBox(height: 3),
      Text(
        value,
        softWrap: wrap,
        overflow: wrap ? null : TextOverflow.visible,
        style: style ?? BvText.mono(context, 19),
      ),
    ],
  );
}
