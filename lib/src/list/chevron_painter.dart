import 'package:flutter/widgets.dart';

/// Internal. The stroked open chevron of a list row or a disclosure group,
/// pointing right and hugging its box.
class ChevronPainter extends CustomPainter {
  /// Creates the painter.
  ChevronPainter({required this.color, required this.stroke});

  /// The stroke's colour.
  final Color color;

  /// The stroke's width.
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    // The stroke is inset by half its width so the round caps stay inside
    // the measured bounds.
    final inset = stroke / 2;
    final path = Path()
      ..moveTo(inset, inset)
      ..lineTo(size.width - inset, size.height / 2)
      ..lineTo(inset, size.height - inset);
    final paint = Paint()
      ..color = color
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(ChevronPainter old) =>
      old.color != color || old.stroke != stroke;
}
