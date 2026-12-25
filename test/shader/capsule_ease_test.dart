import 'package:adaptive_liquid_glass/src/shader/capsule_ease.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RRect stadium(Rect r) =>
      RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide / 2));

  test('the ends ease into the flat sides, just inside a plain capsule', () {
    const rect = Rect.fromLTWH(10, 20, 274, 62);
    final path = CapsuleEase.path(rect);
    final b = path.getBounds();
    expect(b.left, closeTo(10, 0.01));
    expect(b.top, closeTo(20, 0.01));
    expect(b.right, closeTo(284, 0.01));
    expect(b.bottom, closeTo(82, 0.01));

    // Where the round end starts (31 from the side), a plain capsule still
    // touches its bounds; this one has left them, at every corner alike.
    for (final x in [41.0, 253.0]) {
      expect(path.contains(Offset(x, 20.2)), isFalse);
      expect(path.contains(Offset(x, 81.8)), isFalse);
      expect(path.contains(Offset(x, 20.8)), isTrue);
      expect(path.contains(Offset(x, 81.2)), isTrue);
    }
    // The middle of the flat side stays on them.
    expect(path.contains(const Offset(147, 20.05)), isTrue);
  });

  test('a circle stays a circle', () {
    const rect = Rect.fromLTWH(0, 0, 62, 62);
    final path = CapsuleEase.path(rect);
    final circle = stadium(rect);
    for (var x = 0.5; x < 62; x += 1) {
      for (var y = 0.5; y < 62; y += 1) {
        final p = Offset(x, y);
        if (((p - rect.center).distance - 31).abs() < 0.1) continue;
        expect(path.contains(p), circle.contains(p), reason: '$p');
      }
    }
  });

  test('a capsule barely longer than a circle eases only a little', () {
    const rect = Rect.fromLTWH(0, 0, 63, 62);
    final path = CapsuleEase.path(rect);
    expect(path.getBounds().height, closeTo(62, 0.1));
    expect(path.contains(const Offset(31.5, 0.1)), isTrue);
  });
}
