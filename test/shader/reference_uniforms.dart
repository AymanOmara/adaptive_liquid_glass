import 'dart:math' as math;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_frame_uniforms.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_shape_uniform.dart';

bool _drawable(GlassShapeUniform s) =>
    s.variant != GlassVariant.identity &&
    s.rect.isFinite &&
    s.rect.width > 0 &&
    s.rect.height > 0 &&
    s.radius.isFinite;

/// The plain form of [packGlassUniforms]: every float written anew, nothing
/// kept between frames. Tests hold the fast one to it and the benchmark
/// times them side by side; a layout change goes in both.
List<double> packGlassUniformsReference(GlassFrameUniforms u) {
  final dpr = u.devicePixelRatio;
  final shapes = u.shapes.where(_drawable).take(kMaxPassShapes).toList();
  final f = List<double>.filled(kGlassUniformFloats, 0);

  f[0] = shapes.length.toDouble();
  f[1] = dpr;
  f[2] = u.lightAngle;
  f[3] = u.opaqueColor == null ? 0 : 1;

  f[4] = u.smoothing;
  f[5] = u.constants.cornerExponent;
  f[6] = u.highContrast ? 1 : 0;
  f[7] = u.constants.cornerZone;

  f[kScreenAt] = u.screen?.width ?? 1e9;
  f[kScreenAt + 1] = u.screen?.height ?? 1e9;
  f[kScreenAt + 2] = u.constants
      .of(GlassVariant.regular, u.brightness)
      .edgeSoftness;
  f[kScreenAt + 3] = u.constants
      .of(GlassVariant.clear, u.brightness)
      .edgeSoftness;

  final o = u.opaqueColor;
  if (o != null) {
    f[8] = o.r;
    f[9] = o.g;
    f[10] = o.b;
  }

  final t = u.touch;
  if (t != null) {
    f[12] = t.dx;
    f[13] = t.dy;
    f[14] = u.glow;
  }
  f[15] = u.constants.motion.glowRadius * dpr;

  for (var i = 0; i < shapes.length; i++) {
    final s = shapes[i];
    final v = u.constants.of(s.variant, u.brightness);
    f.setAll(kRectsAt + i * 4, [
      s.rect.left,
      s.rect.top,
      s.rect.width,
      s.rect.height,
    ]);
    // Fill scale for this shape's size (fillSizeRef / fillSizeDrop).
    final halfMin = math.min(s.rect.width, s.rect.height) / 2 / dpr;
    final fillScale = v.fillSizeRef > 0
        ? 1 - v.fillSizeDrop * (1 - math.min(1.0, halfMin / v.fillSizeRef))
        : 1.0;
    f.setAll(kInfoAt + i * 4, [
      s.radius,
      s.variant == GlassVariant.clear ? 1 : 0,
      // 0: the global exponent and continuous-corner zone (uGlobal2.yw).
      s.cornerExponent ?? 0,
      fillScale,
    ]);
    final tint = s.tint;
    final clip = s.clip;
    f.setAll(kExtraAt + i * 4, [
      s.group.toDouble(),
      s.smoothing ?? u.smoothing,
      s.opacity,
      s.light,
    ]);
    f.setAll(kClipAt + i * 4, [
      clip?.left ?? -1e9,
      clip?.top ?? -1e9,
      clip?.right ?? 1e9,
      clip?.bottom ?? 1e9,
    ]);
    final extra = extraBlurOf(s, u);
    if (extra != null) {
      f.setAll(kBlurAt + i * 4, [extra.$1 * dpr, extra.$2 * dpr, extra.$3, 0]);
    }
    f[kBlurAt + i * 4 + 3] = v.pageShare;
    if (tint != null) {
      f.setAll(kTintsAt + i * 4, [
        tint.r,
        tint.g,
        tint.b,
        v.tintStrength * tint.a,
      ]);
    }
  }

  final variantSets = [
    u.constants.of(GlassVariant.regular, u.brightness),
    u.constants.of(GlassVariant.clear, u.brightness),
  ];
  var k = kVarAt;
  for (final v in variantSets) {
    // The frost blur is the composed ImageFilter, not a uniform.
    f.setAll(k, [
      v.lensDecay * dpr,
      v.lensBand * dpr,
      v.lensStrength,
      v.dispersion,
    ]);
    f.setAll(k + 4, [v.rimWidth * dpr, v.rimIntensity, v.fillOpacity, v.dim]);
    f.setAll(k + 8, [
      v.shadowRadius * dpr,
      v.shadowOpacity,
      v.tintStrength,
      v.lensSizeRef * dpr,
    ]);
    f.setAll(k + 12, [
      v.fillColor.r,
      v.fillColor.g,
      v.fillColor.b,
      v.saturation,
    ]);
    f.setAll(k + 16, [
      v.frostWideSigma * dpr,
      v.frostWideMixEdge,
      v.frostWideMixCentre,
      v.frostWideSizeRef * dpr,
    ]);
    f.setAll(k + 20, [
      v.frostWideSizeDrop,
      v.glowStrength,
      v.postBlurShare.clamp(0.0, kMaxPostBlurShare),
      v.normalRadiusScale,
    ]);
    f.setAll(k + 24, v.toneKnots.sublist(0, 4));
    f.setAll(k + 28, v.toneKnots.sublist(4, 8));
    f.setAll(k + 32, [
      v.toneKnots[8],
      v.lensEdge * dpr,
      v.lensEdgeDecay * dpr,
      v.toneLift,
    ]);
    f.setAll(k + 36, [
      v.rimMix,
      v.rimMixWidth * dpr,
      v.rimMixCut * dpr,
      v.rimMixLumaFloor,
    ]);
    // Post-lens sigma per variant, so a mixed group does not inherit the
    // strongest member's frost (the shader applies the size scale).
    f.setAll(k + 40, [
      v.toneLiftKnee,
      v.toneLiftSizeRef * dpr,
      v.blurSigma *
          math.sqrt(v.postBlurShare.clamp(0.0, kMaxPostBlurShare)) *
          dpr,
      v.blurSizeRef * dpr,
    ]);
    f.setAll(k + 44, [v.rimBack, v.lensVertical, v.rimTint, v.rimHue / 360]);
    k += 48;
  }
  // Small-shape tone curve (Task g13): M–O per variant, appended after both
  // variants' A–L blocks (uVar[24..29]).
  for (final v in variantSets) {
    f.setAll(k, v.smallToneKnots.sublist(0, 4));
    f.setAll(k + 4, v.smallToneKnots.sublist(4, 8));
    f.setAll(k + 8, [
      v.smallToneKnots[8],
      v.smallSizeLo * dpr,
      v.smallSizeHi * dpr,
      v.postJacobianMax,
    ]);
    k += 12;
  }
  // Ambient colour (item 8): P per variant (uVar[30..31]).
  for (final v in variantSets) {
    f.setAll(k, [
      v.ambientMix,
      v.ambientReach * dpr,
      v.toneLumaMix,
      v.shadowOffsetY * dpr,
    ]);
    k += 4;
  }
  // Sideways dispersion and elliptical normals: Q per variant
  // (uVar[32..33]).
  for (final v in variantSets) {
    f.setAll(k, [
      v.dispersionTangent,
      v.lensEllipse,
      v.backdropInset * dpr,
      v.ambientLift,
    ]);
    k += 4;
  }
  // What lies beyond the backdrop inset: R per variant (uVar[34..35]).
  for (final v in variantSets) {
    f.setAll(k, [
      v.backdropReach * dpr,
      v.bandSplitDrop,
      v.pressLift,
      v.smallMaterial == null ? 0 : 1,
    ]);
    k += 4;
  }
  // Without a small material the variant's own values go in, so a merge of
  // a shape that has one with a shape that has none blends between them.
  k = kSmallAt;
  for (final v in variantSets) {
    final s = v.smallMaterial;
    final fill = s?.fillColor ?? v.fillColor;
    f.setAll(k, s?.toneKnots ?? v.toneKnots);
    f.setAll(k + 9, [
      s?.saturation ?? v.saturation,
      s?.toneLumaMix ?? v.toneLumaMix,
      s?.ambientLift ?? v.ambientLift,
      fill.r,
      fill.g,
      fill.b,
      s?.fillOpacity ?? v.fillOpacity,
    ]);
    k += 16;
  }
  // The quadratic lens and the outline, S and T per variant (uQuad).
  k = kQuadAt;
  for (final v in variantSets) {
    final on = v.quadLensBand != 0 || v.quadLensBandPerHalf != 0;
    final max = v.quadLensAmountMax;
    f.setAll(k, [
      on ? v.quadLensAmount * dpr : 0,
      on ? v.quadLensAmountPerHalf : 0,
      on ? v.quadLensBand * dpr : 0,
      on ? v.quadLensBandPerHalf : 0,
      on ? v.quadLensShare : 0,
      v.outline,
      v.outlineSide,
      on ? (max > 0 ? max * dpr : 1e6) * (v.quadLensRound > 0 ? -1 : 1) : 0,
    ]);
    k += 8;
  }
  // Tint shading per variant (uTintShade).
  k = kTintShadeAt;
  for (final v in variantSets) {
    f.setAll(k, [v.tintDeepen, v.tintLighten]);
    k += 2;
  }
  // Tinted outline per variant (uTintLine).
  for (final v in variantSets) {
    f[k++] = v.tintOutline;
  }
  // The lens's colour bands per variant (uSpectrum).
  for (final v in variantSets) {
    f[k++] = v.lensSpectrum * dpr;
  }
  return f;
}
