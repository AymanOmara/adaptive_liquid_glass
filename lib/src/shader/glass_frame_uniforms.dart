import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/glass_constants.dart';
import '../core/glass_variant.dart';
import '../core/glass_variant_constants.dart';
import 'glass_shape_uniform.dart';

/// First float index after the engine-owned `uSize` vec2.
const int kFirstUserFloat = 2;

/// Shapes one shader pass can draw (`uRects[24]` in the shader).
const int kMaxPassShapes = 24;

/// First float of each per-shape array and of `uVar`, after `uSize`.
const int kRectsAt = 16;

/// See [kRectsAt].
const int kInfoAt = kRectsAt + 4 * kMaxPassShapes;

/// See [kRectsAt].
const int kTintsAt = kInfoAt + 4 * kMaxPassShapes;

/// See [kRectsAt].
const int kVarAt = kTintsAt + 4 * kMaxPassShapes;

/// See [kRectsAt].
const int kExtraAt = kVarAt + 4 * 36;

/// See [kRectsAt].
const int kClipAt = kExtraAt + 4 * kMaxPassShapes;

/// See [kRectsAt].
const int kBlurAt = kClipAt + 4 * kMaxPassShapes;

/// See [kRectsAt].
const int kSmallAt = kBlurAt + 4 * kMaxPassShapes;

/// Everything the shader needs for one frame.
@immutable
class GlassFrameUniforms {
  /// Creates frame uniforms.
  const GlassFrameUniforms({
    required this.shapes,
    required this.devicePixelRatio,
    required this.lightAngle,
    required this.smoothing,
    required this.constants,
    this.brightness = Brightness.light,
    this.highContrast = false,
    this.opaqueColor,
    this.touch,
    this.glow = 0,
    this.blurSigma = 0,
    this.blurAspect = 1,
  });

  /// Light or dark appearance (selects constant sets).
  final Brightness brightness;

  /// Shapes to draw (already union-merged).
  final List<GlassShapeUniform> shapes;

  /// Physical px per logical px.
  final double devicePixelRatio;

  /// Light direction, radians, y-down.
  final double lightAngle;

  /// Smooth-min radius in physical px
  /// (`mergeFactor` × group spacing × dpr).
  final double smoothing;

  /// Rendering constants.
  final GlassConstants constants;

  /// Increase Contrast is on.
  final bool highContrast;

  /// Non-null when Reduce Transparency forces an opaque surface.
  final Color? opaqueColor;

  /// Touch point, physical px, texture space.
  final Offset? touch;

  /// Touch glow strength 0..1: the pressed member's press light
  /// (`GlassPressGeometry.light`).
  final double glow;

  /// The blur already applied to the input (logical px): each shape's
  /// [GlassShapeUniform.blurSigma] beyond it is added in the shader.
  final double blurSigma;

  /// sigmaX / [blurSigma].
  final double blurAspect;
}

/// Largest usable `postBlurShare` (the composed blur keeps √0.1 of σ).
const double kMaxPostBlurShare = 0.9;

/// Composed frost sigma (logical px) for a shape of variant constants [v]
/// whose half shorter side is [halfMin]: [GlassVariantConstants.blurSigma]
/// scaled down below `blurSizeRef` and by √(1 − postBlurShare). A group
/// runs one blur with the largest of its members' values.
double composedBlurSigma(GlassVariantConstants v, double halfMin) {
  final ref = v.blurSizeRef;
  final k = ref > 0 ? math.min(1.0, halfMin / ref) : 1.0;
  final share = v.postBlurShare.clamp(0.0, kMaxPostBlurShare);
  return v.blurSigma * k * math.sqrt(1 - share);
}

/// sigmaX / sigma of the composed blur for a shape of [size] (logical px):
/// `(height / width) ^ blurAspectPower`, so a wide shape blurs less along
/// its long axis and more across it (sigmaY = sigma / aspect). 1 when the
/// power is 0 or the shape is square.
double composedBlurAspect(GlassVariantConstants v, Size size) {
  if (v.blurAspectPower == 0 || size.width <= 0 || size.height <= 0) return 1;
  return math.pow(size.height / size.width, v.blurAspectPower).toDouble();
}

/// The frost [s] wants beyond the input's blur ([u]'s), per axis in
/// logical px, and the taps the shader spends on it; null when there is
/// none worth drawing (under 0.1 px). Gaussians compose by their variances.
(double, double, double)? extraBlurOf(
  GlassShapeUniform s,
  GlassFrameUniforms u,
) {
  if (s.blurSigma <= 0) return null;
  double extra(double want, double have) =>
      math.sqrt(math.max(0.0, want * want - have * have));
  final ia = u.blurSigma > 0 ? u.blurAspect : 1.0;
  final haveX = u.blurSigma * ia;
  final haveY = u.blurSigma / ia;
  final x = extra(s.blurSigma * s.blurAspect, haveX);
  final y = extra(s.blurSigma / s.blurAspect, haveY);
  if (math.max(x, y) < 0.1) return null;
  // Sparse taps alias less on a smoother input; measured on text and photo
  // backdrops (error under about 1.5 of 255 mean up to 4x, 2.6 at 7x).
  final ratio = math.max(x, y) / math.max(math.min(haveX, haveY), 0.25);
  final taps = ratio <= 1.5
      ? 12.0
      : ratio <= 2.5
      ? 16.0
      : ratio <= 4
      ? 24.0
      : 32.0;
  return (x, y, taps);
}

bool _drawable(GlassShapeUniform s) =>
    s.variant != GlassVariant.identity &&
    s.rect.isFinite &&
    s.rect.width > 0 &&
    s.rect.height > 0 &&
    s.radius.isFinite;

/// Merges shapes that share a non-null `unionId` into their bounding rect,
/// keeping the smallest radius and the first shape's variant, tint and
/// corner exponent.
List<GlassShapeUniform> mergeUnions(List<GlassShapeUniform> shapes) {
  final out = <GlassShapeUniform>[];
  final byId = <Object, int>{};
  for (final s in shapes) {
    final id = s.unionId;
    final at = id == null ? null : byId[id];
    if (at == null) {
      if (id != null) byId[id] = out.length;
      out.add(s);
      continue;
    }
    final prev = out[at];
    final rect = prev.rect.expandToInclude(s.rect);
    out[at] = GlassShapeUniform(
      rect: rect,
      radius: math.min(math.min(prev.radius, s.radius), rect.shortestSide / 2),
      variant: prev.variant,
      tint: prev.tint,
      unionId: id,
      cornerExponent: prev.cornerExponent,
      group: prev.group,
      smoothing: prev.smoothing,
      opacity: prev.opacity,
      clip: prev.clip,
      light: math.max(prev.light, s.light),
      blurSigma: prev.blurSigma >= s.blurSigma ? prev.blurSigma : s.blurSigma,
      blurAspect: prev.blurSigma >= s.blurSigma
          ? prev.blurAspect
          : s.blurAspect,
    );
  }
  return out;
}

/// Number of user floats after `uSize`.
const int kGlassUniformFloats = kSmallAt + 4 * 8;

/// Packs [u] into the float layout documented in `shaders/liquid_glass.frag`
/// (N = [kMaxPassShapes] = 24):
///
/// | floats  | uniform        | contents                                  |
/// |---------|----------------|-------------------------------------------|
/// | 0–3     | uGlobal        | count, dpr, lightAngle, opaque            |
/// | 4–7     | uGlobal2       | smoothing px, cornerExponent, highContrast, cornerZone |
/// | 8–11    | uOpaque        | rgb                                       |
/// | 12–15   | uTouch         | x, y, glow, glowRadius px                 |
/// | 16–111  | uRects[N]      | x, y, w, h px                             |
/// | 112–207 | uInfo[N]       | radius px, clear?, cornerExponent, fill scale |
/// | 208–303 | uTints[N]      | rgb, strength                             |
/// | 304–399 | uVar[0..23]    | regular A–L, then clear A–L               |
/// | 400–423 | uVar[24..29]   | regular M–O, then clear M–O               |
/// | 424–431 | uVar[30..31]   | regular P, then clear P                   |
/// | 432–439 | uVar[32..33]   | regular Q, then clear Q                   |
/// | 440–447 | uVar[34..35]   | regular R, then clear R                   |
/// | 448–543 | uExtra[N]      | group index, smoothing px, opacity, light |
/// | 544–639 | uClip[N]       | clip x0, y0, x1, y1 px                    |
/// | 640–735 | uBlur[N]       | extra sigma x px, extra sigma y px, taps, 0 |
/// | 736–767 | uSmall[8]      | regular small material, then clear's       |
///
/// Per variant: A = (lens decay px, lens band px, lens strength, dispersion),
/// B = (rim width px, rim intensity, fillOpacity, dim),
/// C = (shadow radius px, shadow opacity, tint strength, lens size ref px),
/// D = (fill r, g, b, saturation),
/// E = (frost wide sigma px, wide mix edge, wide mix centre, wide size ref px),
/// F = (wide size drop, glow strength, post-lens blur share, normal radius
/// scale),
/// G, H, I.x = tone LUT: 9 grey output knots at inputs i/8,
/// I.yzw = (lens edge px, lens edge decay px, tone lift),
/// J = (rim mix, rim mix width px, rim mix cut px, rim mix luma floor),
/// K = (tone lift knee, tone lift size ref px, post-lens sigma px =
/// blurSigma·√postBlurShare, blur size ref px),
/// L = (rim back strength, lens vertical-only weight, rim tint, rim hue turns),
/// M, N, O.x = small-shape tone LUT: 9 grey output knots at inputs i/8,
/// applied after the fill wash and dim, weighted from 1 at smallSizeLo to 0 at
/// smallSizeHi (Task g13), O.yz = (smallSizeLo px, smallSizeHi px),
/// O.w = postJacobianMax (fidelity group 4),
/// P = (ambientMix, ambientReach px, toneLumaMix, shadowOffsetY px) (item 8;
/// P.z round 3),
/// Q = (dispersionTangent, lensEllipse, backdropInset px, ambientLift).
/// R = (backdropReach px, bandSplitDrop, pressLift, small material on?).
///
/// uSmall per variant ([GlassSmallMaterial]): 9 tone knots, saturation,
/// tone luma mix, ambient lift, fill r, g, b, fill opacity.
List<double> packGlassUniforms(GlassFrameUniforms u) {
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
  return f;
}
