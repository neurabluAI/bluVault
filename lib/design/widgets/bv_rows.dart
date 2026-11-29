import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';
import '../bv_text.dart';

/// 51×31 switch: on = `primary`, off = `surface3`, white knob.
class BvSwitch extends StatelessWidget {
  /// Creates the switch.
  const BvSwitch({super.key, required this.value, required this.onChanged});

  /// Current value.
  final bool value;

  /// Called on toggle; `null` disables it.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => CupertinoSwitch(
    value: value,
    onChanged: onChanged,
    activeTrackColor: context.bv.primary,
    inactiveTrackColor: context.bv.surface3,
    thumbColor: Colors.white,
  );
}

/// Group row with a wrapping title, optional hint and a switch.
class BvSwitchRow extends StatelessWidget {
  /// Creates the row.
  const BvSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  /// Title (wraps).
  final String title;

  /// Muted hint.
  final String? subtitle;

  /// Switch value.
  final bool value;

  /// Toggle callback; `null` disables.
  final ValueChanged<bool>? onChanged;

  /// Optional leading icon.
  final String? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  BvIcon(icon!, size: 21, color: c.primaryText),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: BvText.rowTitle(context)),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(subtitle!, style: BvText.footnote(context)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                BvSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-width row button inside its own card (e.g. "Lock now", "Delete
/// vault").
class BvButtonRow extends StatelessWidget {
  /// Creates the button.
  const BvButtonRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.trailing,
  });

  /// Leading icon.
  final String icon;

  /// Label.
  final String label;

  /// Tap callback.
  final VoidCallback? onTap;

  /// Shown in `danger`.
  final bool destructive;

  /// Optional trailing widget (chevron, pill).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final color = destructive ? c.danger : c.primaryText;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              BvIcon(icon, size: 21, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: BvText.body(
                    context,
                    color: color,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// Small pill (e.g. "Later").
class BvPill extends StatelessWidget {
  /// Creates the pill.
  const BvPill(this.text, {super.key});

  /// Text.
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: context.bv.surface2,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: context.bv.muted,
      ),
    ),
  );
}

/// Outlined pill button (e.g. "Block", "Allow again").
class BvPillButton extends StatelessWidget {
  /// Creates the button.
  const BvPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.destructive = false,
  });

  /// Label.
  final String label;

  /// Tap callback.
  final VoidCallback? onPressed;

  /// `danger` border and text.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? context.bv.danger : context.bv.primaryText;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}
