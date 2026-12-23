import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// A track circle and the arc filling it from the top: the circular
/// progress indicator and the capacity gauge. Internal.
class RingPainter extends CustomPainter {
  /// Creates a ring painter.
  RingPainter({
    required this.fraction,
    required this.color,
    required this.track,
    required this.stroke,
    this.rtl = false,
  });

  /// The arc's share of the ring, 0 to 1.
  final double fraction;

  /// The arc's colour.
  final Color color;

  /// The full circle's colour.
  final Color track;

  /// The stroke's width.
  final double stroke;

  /// Whether the arc sweeps counter-clockwise (right to left).
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final radius = math.max(box.shortestSide / 2 - stroke / 2, 0.0);
    final ring = Rect.fromCircle(center: box.center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(ring.center, radius, paint..color = track);
    if (fraction <= 0) return;
    canvas.drawArc(
      ring,
      -math.pi / 2,
      (rtl ? -1 : 1) * fraction * 2 * math.pi,
      false,
      paint..color = color,
    );
  }

  @override
  bool shouldRepaint(RingPainter old) =>
      old.fraction != fraction ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke ||
      old.rtl != rtl;
}
