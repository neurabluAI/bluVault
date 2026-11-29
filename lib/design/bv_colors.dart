import 'package:flutter/material.dart';

/// BluVault colour tokens (see `design_handoff_bluvault_restyle/README.md`).
///
/// Read them with `context.bv` (see [BvColorsContext]).
@immutable
class BvColors extends ThemeExtension<BvColors> {
  /// Creates a token set.
  const BvColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.text,
    required this.muted,
    required this.primary,
    required this.primaryText,
    required this.secure,
    required this.danger,
    required this.success,
    required this.warning,
    required this.onDangerButton,
  });

  /// Light mode.
  static const BvColors light = BvColors(
    bg: Color(0xFFF2F5FB),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE8EDF8),
    surface3: Color(0xFFD3DBEC),
    border: Color(0xFFD5DDEE),
    text: Color(0xFF06164A),
    muted: Color(0xFF54628C),
    primary: Color(0xFF0A3CB4),
    primaryText: Color(0xFF0A3CB4),
    secure: Color(0xFF0079C8),
    danger: Color(0xFFC4283C),
    success: Color(0xFF0B7F58),
    warning: Color(0xFF8F5A00),
    onDangerButton: Color(0xFFFFFFFF),
  );

  /// Dark mode.
  static const BvColors dark = BvColors(
    bg: Color(0xFF000E46),
    surface: Color(0xFF0A1D5C),
    surface2: Color(0xFF001238),
    surface3: Color(0xFF1C3382),
    border: Color.fromRGBO(124, 142, 192, .28),
    text: Color(0xFFF2F6FF),
    muted: Color(0xFFA9B6DC),
    primary: Color(0xFF0A5CD8),
    primaryText: Color(0xFF6CC0FF),
    secure: Color(0xFF2EC8FF),
    danger: Color(0xFFFF7C8A),
    success: Color(0xFF45D9A6),
    warning: Color(0xFFFFC766),
    onDangerButton: Color(0xFF000E46),
  );

  // Fixed colours, the same in both modes.

  /// Illustration ring.
  static const Color steel = Color(0xFF7C8EC0);

  /// Toast background.
  static const Color toastBg = Color(0xFF06164A);

  /// Toast text.
  static const Color toastText = Color(0xFFF2F6FF);

  /// Toast border.
  static const Color toastBorder = Color.fromRGBO(124, 142, 192, .4);

  /// Toast icons.
  static const Color toastWarning = Color(0xFFFFC766);

  /// Toast icons.
  static const Color toastSuccess = Color(0xFF45D9A6);

  /// Toast icons.
  static const Color toastInfo = Color(0xFF2EC8FF);

  /// Scrim behind sheets.
  static const Color sheetScrim = Color.fromRGBO(0, 8, 40, .5);

  /// Scrim behind dialogs.
  static const Color dialogScrim = Color.fromRGBO(0, 8, 40, .55);

  /// Destructive button fill in dialogs (both modes).
  static const Color destructiveFill = Color(0xFFC4283C);

  /// Photo viewer background.
  static const Color viewerBg = Color(0xFF00061F);

  /// Photo viewer bars.
  static const Color viewerBar = Color.fromRGBO(0, 6, 31, .72);

  /// Secondary text in the photo viewer.
  static const Color viewerMuted = Color(0xFFA9B6DC);

  /// Cyan accent on dark surfaces (viewer progress, privacy cover).
  static const Color cyan = Color(0xFF2EC8FF);

  /// Privacy cover gradient, top.
  static const Color coverTop = Color(0xFF001E5E);

  /// Privacy cover gradient, bottom.
  static const Color coverBottom = Color(0xFF000E46);

  /// Video badge on photo tiles.
  static const Color videoBadge = Color.fromRGBO(0, 14, 70, .72);

  /// Empty-state disc gradient.
  static const List<Color> discGradient = [
    Color(0xFF0A3CB4),
    Color(0xFF008CF0),
  ];

  /// Icon colour on the empty-state disc.
  static const Color discIcon = Color(0xFFDDF5FF);

  /// Scaffold background.
  final Color bg;

  /// Cards, list groups, sheets, dialogs, keypad keys.
  final Color surface;

  /// Segmented track, icon tiles, text-field fill, secondary buttons.
  final Color surface2;

  /// Pressed key, switch off-track, sheet grabber.
  final Color surface3;

  /// 1 px hairlines and row dividers.
  final Color border;

  /// Primary text.
  final Color text;

  /// Secondary text, hints, dates.
  final Color muted;

  /// Filled buttons, selected segment, FAB, switch on (white text on it).
  final Color primary;

  /// Text buttons and nav-bar icons.
  final Color primaryText;

  /// Cyan "secure" accent: PIN dots, caret, focus, one-time password.
  final Color secure;

  /// Destructive text and errors.
  final Color danger;

  /// "Sharing" dot, saved check.
  final Color success;

  /// Notice icons.
  final Color warning;

  /// Text on a danger-filled button (white in light, navy in dark).
  final Color onDangerButton;

  @override
  BvColors copyWith() => this;

  @override
  BvColors lerp(ThemeExtension<BvColors>? other, double t) {
    if (other is! BvColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BvColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      surface3: l(surface3, other.surface3),
      border: l(border, other.border),
      text: l(text, other.text),
      muted: l(muted, other.muted),
      primary: l(primary, other.primary),
      primaryText: l(primaryText, other.primaryText),
      secure: l(secure, other.secure),
      danger: l(danger, other.danger),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      onDangerButton: l(onDangerButton, other.onDangerButton),
    );
  }
}

/// `context.bv` gives the current colour tokens.
extension BvColorsContext on BuildContext {
  /// The BluVault colour tokens of the current theme.
  BvColors get bv => Theme.of(this).extension<BvColors>() ?? BvColors.light;
}
