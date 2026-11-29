import 'package:flutter/material.dart';

import 'bv_colors.dart';

/// BluVault type scale (system font; monospace only for values typed on
/// another device).
abstract final class BvText {
  static const List<String> _monoFallback = ['monospace', 'Courier'];

  static TextStyle _s(
    BuildContext context,
    double size,
    FontWeight weight, {
    double? spacing,
    double? height,
    Color? color,
  }) => TextStyle(
    fontSize: size,
    fontWeight: weight,
    letterSpacing: spacing == null ? null : spacing * size,
    height: height,
    color: color ?? context.bv.text,
  );

  /// 30/700 – "BluVault" on vault home.
  static TextStyle largeTitle(BuildContext c) =>
      _s(c, 30, FontWeight.w700, spacing: -0.02);

  /// 28/700 – note title field.
  static TextStyle noteTitle(BuildContext c) =>
      _s(c, 28, FontWeight.w700, spacing: -0.02);

  /// 22/600 – PIN prompt, drive intro heading.
  static TextStyle title(
    BuildContext c, {
    FontWeight weight = FontWeight.w600,
  }) => _s(c, 22, weight, spacing: -0.01, height: 1.25);

  /// 20/700 – navigation titles.
  static TextStyle navTitle(BuildContext c) =>
      _s(c, 20, FontWeight.w700, spacing: -0.01);

  /// 18/700 – dialog titles.
  static TextStyle dialogTitle(BuildContext c) =>
      _s(c, 18, FontWeight.w700, height: 1.3);

  /// 17/400 – body.
  static TextStyle body(BuildContext c, {Color? color}) =>
      _s(c, 17, FontWeight.w400, height: 1.3, color: color);

  /// 17/600 – row titles.
  static TextStyle rowTitle(BuildContext c, {Color? color}) =>
      _s(c, 17, FontWeight.w600, height: 1.3, color: color);

  /// 15/400, line height 1.45 – descriptions and banner text.
  static TextStyle callout(BuildContext c, {Color? color}) =>
      _s(c, 15, FontWeight.w400, height: 1.45, color: color);

  /// 13/400 muted – footnotes, hints, dates.
  static TextStyle footnote(BuildContext c, {Color? color}) =>
      _s(c, 13, FontWeight.w400, height: 1.35, color: color ?? c.bv.muted);

  /// 13/600 muted – section headers.
  static TextStyle sectionHeader(BuildContext c) =>
      _s(c, 13, FontWeight.w600, color: c.bv.muted);

  /// Monospace value.
  static TextStyle mono(
    BuildContext c,
    double size, {
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? spacing,
    double? height,
  }) => TextStyle(
    fontFamily: 'Menlo',
    fontFamilyFallback: _monoFallback,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: spacing == null ? null : spacing * size,
    height: height,
    color: color ?? c.bv.text,
  );
}
