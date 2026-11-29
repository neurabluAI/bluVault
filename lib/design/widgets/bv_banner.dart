import 'package:flutter/material.dart';

import '../bv_colors.dart';
import '../bv_icons.dart';
import '../bv_text.dart';

/// What a [BvBanner] shows.
enum BvBannerKind {
  /// Ongoing work (encrypting): lock icon and an indeterminate bar.
  progress,

  /// Something needs attention.
  warning,

  /// Something failed.
  error,

  /// Neutral information.
  info,

  /// Notice card: info icon in the warning colour (e.g. "keep this screen
  /// open", "previous vault was deleted").
  notice,
}

/// Inline banner card (between tabs and content, or notices on screens).
class BvBanner extends StatelessWidget {
  /// Creates the banner.
  const BvBanner({
    super.key,
    required this.kind,
    required this.text,
    this.onDismiss,
    this.margin,
    this.outlined = false,
  });

  /// Kind of banner.
  final BvBannerKind kind;

  /// Message.
  final String text;

  /// Shows a dismiss ✕ when set.
  final VoidCallback? onDismiss;

  /// Outer margin.
  final EdgeInsetsGeometry? margin;

  /// Draws a 1 px border in the kind's colour instead of the hairline.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = context.bv;
    final (icon, color) = switch (kind) {
      BvBannerKind.progress => (BvIcons.lock, c.secure),
      BvBannerKind.warning => (BvIcons.warn, c.warning),
      BvBannerKind.error => (BvIcons.warn, c.danger),
      BvBannerKind.info => (BvIcons.info, c.secure),
      BvBannerKind.notice => (BvIcons.info, c.warning),
    };
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: outlined ? color : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              12,
              onDismiss == null ? 14 : 4,
              12,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: BvIcon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: BvText.callout(context))),
                if (onDismiss != null)
                  SizedBox(
                    width: 36,
                    height: 24,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      onPressed: onDismiss,
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      icon: BvIcon(BvIcons.x, size: 16, color: c.muted),
                    ),
                  ),
              ],
            ),
          ),
          if (kind == BvBannerKind.progress)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(minHeight: 3),
            ),
        ],
      ),
    );
  }
}
