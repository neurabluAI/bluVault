import 'package:flutter/widgets.dart';

/// BluVault icon set: outlined, 2 px stroke, round caps and joins, 24 grid.
///
/// The paths are the SVG paths of the design handoff prototype.
abstract final class BvIcons {
  static const String lock =
      'M5 11h14a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2z M7 11V7a5 5 0 0 1 10 0v4';
  static const String sliders =
      'M4 7h9 M17 7h3 M4 17h3 M11 17h9 M15 5a2 2 0 1 0 0 4a2 2 0 0 0 0-4z M9 15a2 2 0 1 0 0 4a2 2 0 0 0 0-4z';
  static const String drive = 'M3 4h18v12H3z M8 20h8 M12 16v4';
  static const String plus = 'M12 5v14 M5 12h14';
  static const String back = 'M15 18l-6-6 6-6';
  static const String chevron = 'M9 18l6-6-6-6';
  static const String more =
      'M5 10.9a1.1 1.1 0 1 0 0 2.2a1.1 1.1 0 0 0 0-2.2z M12 10.9a1.1 1.1 0 1 0 0 2.2a1.1 1.1 0 0 0 0-2.2z M19 10.9a1.1 1.1 0 1 0 0 2.2a1.1 1.1 0 0 0 0-2.2z';
  static const String folder =
      'M3 6a2 2 0 0 1 2-2h4l2 3h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z';
  static const String move =
      'M3 6a2 2 0 0 1 2-2h4l2 3h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z M9 14h6 M13 12l2 2-2 2';
  static const String note =
      'M6 2h9l5 5v13a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2z M14 2v6h6 M8 13h8 M8 17h5';
  static const String file =
      'M6 2h9l5 5v13a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2z M14 2v6h6';
  static const String image =
      'M5 3h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z M3 16l5-5 4 4 3-3 6 6 M15.5 8.5h.01';
  static const String video = 'M3 6h12v12H3z M15 10l6-3v10l-6-3';
  static const String audio =
      'M9 18V5l11-2v13 M9 18a3 3 0 1 1-6 0a3 3 0 0 1 6 0z M20 16a3 3 0 1 1-6 0a3 3 0 0 1 6 0z';
  static const String camera =
      'M4 7h3l2-3h6l2 3h3a1 1 0 0 1 1 1v11a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V8a1 1 0 0 1 1-1z M12 17a4 4 0 1 0 0-8a4 4 0 0 0 0 8z';
  static const String trash =
      'M4 7h16 M9 7V4h6v3 M6 7l1 14h10l1-14 M10 11v6 M14 11v6';
  static const String edit = 'M4 20h4L20 8l-4-4L4 16z';
  static const String copy = 'M9 9h11v11H9z M5 15H4V4h11v1';
  static const String play = 'M7 4l13 8-13 8z';
  static const String pause = 'M8 5v14 M16 5v14';
  static const String backspace =
      'M9 5h11a1 1 0 0 1 1 1v12a1 1 0 0 1-1 1H9l-6-7z M13 10l4 4 M17 10l-4 4';
  static const String face =
      'M4 8V5a1 1 0 0 1 1-1h3 M16 4h3a1 1 0 0 1 1 1v3 M20 16v3a1 1 0 0 1-1 1h-3 M8 20H5a1 1 0 0 1-1-1v-3 M9 9v2 M15 9v2 M12 9v4h-1 M9 15.5c1.8 1.4 4.2 1.4 6 0';
  static const String shield =
      'M12 2l8 3v6c0 5-3.4 9.3-8 11c-4.6-1.7-8-6-8-11V5z';
  static const String check = 'M5 12l5 5 9-10';
  static const String x = 'M6 6l12 12 M18 6L6 18';

  /// Source code (angle brackets).
  static const String code = 'M8 6l-6 6 6 6 M16 6l6 6-6 6';
  static const String warn = 'M12 3l10 18H2z M12 10v5 M12 18h.01';
  static const String info =
      'M12 22a10 10 0 1 0 0-20a10 10 0 0 0 0 20z M12 11v6 M12 7.5h.01';
  static const String wifi =
      'M2 9a15 15 0 0 1 20 0 M5.5 12.5a10 10 0 0 1 13 0 M9 16a5 5 0 0 1 6 0 M12 19.5h.01';

  /// Fingerprint (for devices with Touch ID / fingerprint sensors), drawn
  /// in the same style.
  static const String fingerprint =
      'M12 11c0 3.5-1 6-2.5 8 M15.5 12.5c0 2.5-.5 4.6-1.4 6.5 M8.5 9a3.5 3.5 0 0 1 7 0v1 M5 16c.6-1.6 1-3.6 1-6a6 6 0 0 1 12 0c0 1.2-.1 2.3-.3 3.4 M7.5 21c.9-1 1.5-2.2 1.9-3.6';
}

/// Draws one of the [BvIcons] paths.
class BvIcon extends StatelessWidget {
  /// Creates the icon from an SVG path on a 24×24 grid.
  const BvIcon(
    this.path, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 2,
    this.semanticLabel,
  });

  /// SVG path data (24×24 view box).
  final String path;

  /// Rendered size.
  final double size;

  /// Stroke colour; defaults to the ambient [IconTheme] colour.
  final Color? color;

  /// Stroke width in grid units.
  final double strokeWidth;

  /// Accessibility label.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colour =
        color ?? IconTheme.of(context).color ?? const Color(0xFF000000);
    final icon = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _BvIconPainter(_SvgPath.parse(path), colour, strokeWidth),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: icon)
        : Semantics(label: semanticLabel, child: icon);
  }
}

class _BvIconPainter extends CustomPainter {
  _BvIconPainter(this.path, this.color, this.strokeWidth);

  final Path path;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_BvIconPainter old) =>
      old.path != path || old.color != color || old.strokeWidth != strokeWidth;
}

/// Minimal SVG path parser (M L H V C A Z, absolute and relative) with a
/// cache, enough for the icon set.
abstract final class _SvgPath {
  static final Map<String, Path> _cache = {};
  static final RegExp _token = RegExp(
    r'[MmLlHhVvCcAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?',
  );

  static Path parse(String d) => _cache.putIfAbsent(d, () => _parse(d));

  static Path _parse(String d) {
    final tokens = _token.allMatches(d).map((m) => m.group(0)!).toList();
    final path = Path();
    var i = 0;
    var cmd = 'M';
    var x = 0.0, y = 0.0, startX = 0.0, startY = 0.0;
    bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
    double next() => double.parse(tokens[i++]);

    while (i < tokens.length) {
      if (isCmd(tokens[i])) cmd = tokens[i++];
      final rel = cmd == cmd.toLowerCase();
      switch (cmd.toUpperCase()) {
        case 'M':
          x = (rel ? x : 0) + next();
          y = (rel ? y : 0) + next();
          path.moveTo(x, y);
          startX = x;
          startY = y;
          cmd = rel ? 'l' : 'L'; // further pairs are line-tos
        case 'L':
          x = (rel ? x : 0) + next();
          y = (rel ? y : 0) + next();
          path.lineTo(x, y);
        case 'H':
          x = (rel ? x : 0) + next();
          path.lineTo(x, y);
        case 'V':
          y = (rel ? y : 0) + next();
          path.lineTo(x, y);
        case 'C':
          final x1 = (rel ? x : 0) + next(), y1 = (rel ? y : 0) + next();
          final x2 = (rel ? x : 0) + next(), y2 = (rel ? y : 0) + next();
          x = (rel ? x : 0) + next();
          y = (rel ? y : 0) + next();
          path.cubicTo(x1, y1, x2, y2, x, y);
        case 'A':
          final rx = next(), ry = next(), rotation = next();
          final largeArc = next() != 0, sweep = next() != 0;
          x = (rel ? x : 0) + next();
          y = (rel ? y : 0) + next();
          path.arcToPoint(
            Offset(x, y),
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: largeArc,
            clockwise: sweep,
          );
        case 'Z':
          path.close();
          x = startX;
          y = startY;
        default:
          i++; // unknown token: skip
      }
    }
    return path;
  }
}
