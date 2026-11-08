import 'package:flutter/material.dart';

/// Centered hint shown when a tab has no items.
class EmptyHint extends StatelessWidget {
  /// Creates the hint.
  const EmptyHint({super.key, required this.text});

  /// The hint text.
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text, textAlign: TextAlign.center),
      ),
    );
  }
}
