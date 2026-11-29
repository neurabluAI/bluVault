import 'package:flutter/material.dart';

/// The app icon at [size], corner radius 22.5 %.
class BvAppIcon extends StatelessWidget {
  /// Creates the icon.
  const BvAppIcon({super.key, required this.size, this.glow = false});

  /// Edge length.
  final double size;

  /// Faint cyan ring and glow (privacy cover).
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * .225);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: glow
            ? const [
                BoxShadow(
                  color: Color.fromRGBO(46, 200, 255, .3),
                  spreadRadius: 1,
                ),
                BoxShadow(
                  color: Color.fromRGBO(0, 140, 240, .35),
                  offset: Offset(0, 12),
                  blurRadius: 40,
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.asset(
          'assets/app_icon.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
