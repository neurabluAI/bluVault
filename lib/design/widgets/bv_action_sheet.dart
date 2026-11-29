import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';
import '../bv_text.dart';

/// One row of a [showBvActionSheet].
class BvSheetAction<T> {
  /// Creates the action.
  const BvSheetAction({
    required this.value,
    required this.icon,
    required this.label,
    this.destructive = false,
  });

  /// Returned when chosen.
  final T value;

  /// One of [BvIcons].
  final String icon;

  /// Label.
  final String label;

  /// Shown in `danger`.
  final bool destructive;
}

/// Bottom sheet with a muted title and action rows; returns the chosen
/// value or `null`.
Future<T?> showBvActionSheet<T>(
  BuildContext context, {
  required String title,
  required List<BvSheetAction<T>> actions,
}) {
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final c = sheetContext.bv;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BvText.sectionHeader(sheetContext),
                ),
              ),
              for (final action in actions)
                InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(action.value),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          BvIcon(
                            action.icon,
                            size: 22,
                            color: action.destructive
                                ? c.danger
                                : c.primaryText,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              action.label,
                              style: BvText.body(
                                sheetContext,
                                color: action.destructive ? c.danger : c.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
