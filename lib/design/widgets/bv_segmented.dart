import 'package:flutter/material.dart';

import '../bv_colors.dart';

/// Segmented control: `surface2` track, selected segment filled `primary`
/// with white text.
class BvSegmented extends StatelessWidget {
  /// Creates the control.
  const BvSegmented({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.trackRadius = 11,
    this.segmentRadius = 8,
  });

  /// Segment labels.
  final List<String> labels;

  /// Selected index.
  final int selected;

  /// Called with the tapped index.
  final ValueChanged<int> onSelected;

  /// Track corner radius.
  final double trackRadius;

  /// Segment corner radius.
  final double segmentRadius;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(trackRadius),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.ease,
                    constraints: const BoxConstraints(minHeight: 32),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? c.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(segmentRadius),
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: i == selected ? Colors.white : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
