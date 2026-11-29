import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';
import '../bv_text.dart';

/// Navigation row: back chevron · title (with optional subtitle) · actions.
class BvNavBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates the bar.
  const BvNavBar({
    super.key,
    this.title,
    this.subtitle,
    this.titleWidget,
    this.actions = const [],
    this.centerTitle = false,
    this.foreground,
    this.background,
    this.showBack = true,
  });

  /// Title text.
  final String? title;

  /// Muted line below the title (e.g. breadcrumb, file size).
  final String? subtitle;

  /// Custom title widget (overrides [title]).
  final Widget? titleWidget;

  /// Trailing buttons.
  final List<Widget> actions;

  /// Centre the title (viewers, note editor).
  final bool centerTitle;

  /// Icon and title colour override.
  final Color? foreground;

  /// Background override.
  final Color? background;

  /// Whether to show the back chevron.
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final fg = foreground ?? c.primaryText;
    final title =
        titleWidget ??
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centerTitle
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (this.title != null)
              Text(
                this.title!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: centerTitle
                    ? BvText.rowTitle(
                        context,
                        color: foreground,
                      ).copyWith(fontSize: 16)
                    : BvText.navTitle(context).copyWith(color: foreground),
              ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: BvText.footnote(context).copyWith(fontSize: 12.5),
              ),
          ],
        );
    return Material(
      color: background ?? c.bg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: preferredSize.height,
          child: Row(
            children: [
              if (showBack && Navigator.of(context).canPop())
                SizedBox.square(
                  dimension: 44,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: BvIcon(BvIcons.back, size: 26, color: fg),
                  ),
                )
              else
                const SizedBox(width: 16),
              Expanded(child: centerTitle ? Center(child: title) : title),
              if (actions.isEmpty && centerTitle) const SizedBox(width: 44),
              ...actions,
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// 44×44 icon button in `primaryText` (or [color]).
class BvIconButton extends StatelessWidget {
  /// Creates the button.
  const BvIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    this.size = 24,
  });

  /// One of [BvIcons].
  final String icon;

  /// Tooltip / accessibility label.
  final String tooltip;

  /// Tap callback.
  final VoidCallback? onPressed;

  /// Colour override.
  final Color? color;

  /// Icon size.
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: IconButton(
      padding: EdgeInsets.zero,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: BvIcon(icon, size: size, color: color ?? context.bv.primaryText),
    ),
  );
}
