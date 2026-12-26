import 'dart:math' as math;

import 'package:adaptive_liquid_glass/src/core/glass_constants.dart';
import 'package:adaptive_liquid_glass/src/core/glass_ios27.dart';
import 'package:adaptive_liquid_glass/src/core/glass_variant_constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const standard = GlassConstants.standard;

  test('iOS 26 and other platforms keep the standard glass', () {
    for (final v in [null, 18, 26]) {
      expect(GlassIos27.resolve(standard, v), same(standard));
      expect(GlassIos27.resolveLight(1, 1, v), 1);
    }
  });

  test('iOS 27 swaps all four and lights from above', () {
    final c = GlassIos27.resolve(standard, 27);
    expect(c.regular, isNot(standard.regular));
    expect(c.regularDark, isNot(standard.regularDark));
    expect(c.clear, isNot(standard.clear));
    expect(c.clearDark, isNot(standard.clearDark));
    expect(c.motion, standard.motion);
    expect(c.clear.toneKnots, c.clearDark.toneKnots);
    expect(c.regularDark.smallMaterial, isNotNull);
    expect(c.regular.smallMaterial, isNull);
    expect(GlassIos27.resolveLight(1, 1, 27), math.pi / 2);
  });

  test('iOS 27 bends clear glass along a quarter circle, iOS 26 does not', () {
    final c = GlassIos27.resolve(standard, 27);
    expect((c.clear.quadLensRound, c.clearDark.quadLensRound), (1, 1));
    expect((c.clear.quadLensBand, c.clear.quadLensAmountMax), (20, 60));
    expect(standard.clear.quadLensRound, 0);
    expect(standard.clear.hasQuadLens, isFalse);
  });

  test(
    'iOS 27 bends regular glass along a quarter circle, iOS 26 does not',
    () {
      final c = GlassIos27.resolve(standard, 27);
      for (final g in [c.regular, c.regularDark]) {
        expect(g.quadLensRound, 1);
        expect((g.quadLensAmount, g.quadLensAmountPerHalf), (0, 1));
        expect((g.quadLensBand, g.quadLensBandPerHalf), (0, 0.5));
        expect(g.quadLensAmountMax, 60);
      }
      for (final g in [standard.regular, standard.regularDark]) {
        expect(g.quadLensRound, 0);
      }
    },
  );

  test('iOS 27 outlines tinted light glass in its tint, iOS 26 does not', () {
    final c = GlassIos27.resolve(standard, 27);
    expect(c.regular.tintOutline, greaterThan(0));
    expect((c.regularDark.tintOutline, c.clear.tintOutline), (0, 0));
    expect(standard.regular.tintOutline, 0);
  });

  test('iOS 27 shades a tint by the page under it, iOS 26 does not', () {
    final c = GlassIos27.resolve(standard, 27);
    expect(c.regular.tintDeepen, greaterThan(0));
    expect(c.regularDark.tintLighten, greaterThan(0));
    for (final g in [standard.regular, standard.regularDark]) {
      expect((g.tintDeepen, g.tintLighten), (0, 0));
    }
  });

  test("an app's own glass and light are kept", () {
    final own = GlassVariantConstants.fromJson({
      'blurSigma': 3.0,
    }, standard.regular);
    final c = GlassIos27.resolve(standard.copyWith(regular: own), 27);
    expect(c.regular, own);
    expect(GlassIos27.resolveLight(2, 1, 27), 2);
  });
}
