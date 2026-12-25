import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// iOS 27's tab bar capsule. Its flat sides run into the round ends
/// gradually: over [_reach] of a radius on the flat side and the whole end,
/// the outline lies up to 1.5 % of a radius inside a plain capsule's
/// (measured on iOS 27.0, within 0.25 px). The shader's `shapeOf` draws the
/// same outline.
abstract final class CapsuleEase {
  /// The corner exponent that asks the shader for this outline: circular
  /// arcs (2), marked by the sign.
  static const double exponent = -2;

  static const double _reach = 0.53;
  static const double _depth = 0.1025;

  /// How far inside a plain capsule the outline is, in radii, [u] radii
  /// past the start of the round end (negative on the flat side).
  static double _inset(double u) {
    final s = (u + _reach).clamp(0.0, 1.0);
    return _depth * s * s * (1 - s);
  }

  /// The outline in [rect]. One too short for the ease has less of it; a
  /// circle has none.
  static Path path(Rect rect) {
    final r = rect.shortestSide / 2;
    final flat = rect.width / 2 - r;
    if (flat <= 0) {
      return Path()
        ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)));
    }
    final room = (flat / (_reach * r)).clamp(0.0, 1.0);
    double at(double u) => r * (1 - room * _inset(u));
    const steps = 48;
    // A quarter from the centre, from the flat side to the tip.
    final quarter = [
      for (var i = 0; i < steps; i++)
        if (-_reach * (1 - i / steps) * r >= -flat)
          Offset(
            flat - _reach * (1 - i / steps) * r,
            at(-_reach * (1 - i / steps)),
          ),
      for (var i = 0; i <= steps; i++)
        Offset(flat, 0) +
            Offset.fromDirection(
              math.pi / 2 * (1 - i / steps),
              at(math.sin(math.pi / 2 * i / steps)),
            ),
    ];
    final c = rect.center;
    return Path()..addPolygon([
      for (final p in quarter) c + Offset(p.dx, -p.dy),
      for (final p in quarter.reversed) c + p,
      for (final p in quarter) c + Offset(-p.dx, p.dy),
      for (final p in quarter.reversed) c - p,
    ], true);
  }
}
