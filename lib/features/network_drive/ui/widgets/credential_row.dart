import 'package:flutter/material.dart';

/// A label with a large, monospaced value (address, password, fingerprint).
class CredentialRow extends StatelessWidget {
  /// Creates the row.
  const CredentialRow({
    super.key,
    required this.label,
    required this.value,
    this.large = false,
  });

  /// What the value is.
  final String label;

  /// The value to type on the computer.
  final String value;

  /// Whether to show the value extra large.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          Text(
            value,
            style:
                (large ? theme.textTheme.titleLarge : theme.textTheme.bodyLarge)
                    ?.copyWith(fontFamily: 'monospace'),
          ),
        ],
      ),
    );
  }
}
