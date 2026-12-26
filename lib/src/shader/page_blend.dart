import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/glass_constants.dart';
import '../core/glass_variant_constants.dart';
import 'glass_frame_uniforms.dart';
import 'glass_shape_uniform.dart';

/// The page laid over glass, in a pass of its own right after the glass's,
/// because that one is only given the blurred page and never sees its own
/// result. Both must share a [BackdropKey], so this one reads the page from
/// before the glass.
class PageBlend {
  const PageBlend._(this.uniforms, this.blendMode);

  /// The passes over the glass of [u], none if none of it asks for one: the
  /// nearly sharp copy of the glass (`GlassVariantConstants.pageMix`), then
  /// the page where it is darker or lighter than the glass
  /// (`GlassVariantConstants.pageBlend`).
  ///
  /// In that order: where the GPU cannot read its own target, lighten and
  /// darken overwrite the saved page the copy needs.
  static List<PageBlend> of(GlassFrameUniforms u) {
    if (u.opaqueColor != null) return const [];
    var blend = 0.0;
    var mix = false;
    for (final s in u.shapes) {
      final c = u.constants.of(s.variant, u.brightness);
      if (_weight(c, s, u) > 0) blend = c.pageBlend;
      if (c.pageMix != 0) mix = true;
    }
    return [
      if (mix)
        PageBlend._(
          _uniforms(
            u,
            _copies[u.constants] ??= _each(u.constants, _copy),
            copy: true,
          ),
          BlendMode.srcOver,
        ),
      if (blend != 0)
        PageBlend._(
          _uniforms(u, _pages[u.constants] ??= _each(u.constants, _page)),
          blend < 0 ? BlendMode.darken : BlendMode.lighten,
        ),
    ];
  }

  static final _pages = Expando<GlassConstants>();
  static final _copies = Expando<GlassConstants>();

  static GlassConstants _each(
    GlassConstants c,
    GlassVariantConstants Function(GlassVariantConstants) f,
  ) => c.copyWith(
    regular: f(c.regular),
    clear: f(c.clear),
    regularDark: f(c.regularDark),
    clearDark: f(c.clearDark),
  );

  /// How much of `pageBlend` [s] has at its size (0..1).
  static double _weight(
    GlassVariantConstants c,
    GlassShapeUniform s,
    GlassFrameUniforms u,
  ) {
    if (c.pageBlend == 0) return 0;
    final hi = c.pageBlendSizeHi;
    if (hi <= 0) return 1;
    final half = s.rect.shortestSide / 2 / u.devicePixelRatio;
    final span = math.max(hi - c.pageBlendSizeLo, 1e-3);
    return ((hi - half) / span).clamp(0.0, 1.0);
  }

  /// [u] drawn with [constants]; the [copy] keeps the glass's lights.
  static GlassFrameUniforms _uniforms(
    GlassFrameUniforms u,
    GlassConstants constants, {
    bool copy = false,
  }) => GlassFrameUniforms(
    shapes: [
      for (final s in u.shapes)
        GlassShapeUniform(
          rect: s.rect,
          radius: s.radius,
          variant: s.variant,
          tint: s.tint,
          unionId: s.unionId,
          cornerExponent: s.cornerExponent,
          group: s.group,
          smoothing: s.smoothing,
          opacity: copy
              ? s.opacity
              : s.opacity *
                    _weight(u.constants.of(s.variant, u.brightness), s, u),
          clip: s.clip,
          light: copy ? s.light : 0,
          blurSigma: u.constants.of(s.variant, u.brightness).pageBlendSigma,
        ),
    ],
    devicePixelRatio: u.devicePixelRatio,
    lightAngle: u.lightAngle,
    smoothing: u.smoothing,
    constants: constants,
    brightness: u.brightness,
    highContrast: u.highContrast,
    touch: copy ? u.touch : null,
    glow: copy ? u.glow : 0,
    screen: u.screen,
  );

  /// What the glass shader draws in this pass.
  final GlassFrameUniforms uniforms;

  /// How that goes over the glass.
  final BlendMode blendMode;

  // How iOS 27 bends this page along the whole outline, measured with lined
  // pages (`GlassVariantConstants.lensBand` and so on): about 24 points
  // inward at the edge, gone 15 points in.
  static const double _lensBand = 15.72;
  static const double _lensStrength = -1.63;
  static const double _lensDecay = 4.53;

  /// Glass that is only the page, its colours strengthened and bent at the
  /// edge, covering `pageBlend` of what is under it.
  static GlassVariantConstants _page(GlassVariantConstants c) =>
      GlassVariantConstants(
        blurSigma: 0,
        lensBand: _lensBand,
        lensStrength: _lensStrength,
        lensDecay: _lensDecay,
        lensSizeRef: 0,
        dispersion: 0,
        rimWidth: 0,
        rimIntensity: 0,
        fillColor: c.fillColor,
        fillOpacity: 0,
        tintStrength: c.tintStrength,
        saturation: c.pageBlendSaturation,
        dim: 0,
        shadowRadius: 0,
        shadowOpacity: 0,
        glowStrength: 0,
        pageShare: 1 - c.pageBlend.abs(),
        quadLensAmount: c.quadLensAmount,
        quadLensAmountPerHalf: c.quadLensAmountPerHalf,
        quadLensAmountMax: c.quadLensAmountMax,
        quadLensBand: c.quadLensBand,
        quadLensBandPerHalf: c.quadLensBandPerHalf,
        quadLensRound: c.quadLensRound,
        normalRadiusScale: c.normalRadiusScale,
        edgeSoftness: c.edgeSoftness,
        capsuleEase: c.capsuleEase,
      );

  /// The glass [c] nearly unblurred, covering `pageMix` of what is under it.
  static GlassVariantConstants _copy(GlassVariantConstants c) =>
      GlassVariantConstants.fromJson({
        'blurSigma': 0,
        'postBlurShare': 0,
        'frostWideSigma': 0,
        'saturation': c.pageBlendSaturation,
        'quadLensShare': 1,
        'outline': 0,
        'outlineSide': 0,
        'tintOutline': 0,
        'shadowOpacity': 0,
        'pageShare': 1 - c.pageMix,
      }, c);

  /// Paints the pass over [bounds] with [shader], which must not be the
  /// glass's own.
  void paint(
    PaintingContext context,
    Offset offset,
    Rect bounds,
    ui.FragmentShader shader,
    BackdropKey key,
  ) {
    final floats = packGlassUniforms(uniforms);
    for (var i = 0; i < floats.length; i++) {
      shader.setFloat(kFirstUserFloat + i, floats[i]);
    }
    final page = BackdropFilterLayer(
      filter: ui.ImageFilter.shader(shader),
      blendMode: blendMode,
    )..backdropKey = key;
    context.pushClipRect(
      true,
      offset,
      bounds,
      (ctx, o) => ctx.pushLayer(page, (_, _) {}, o),
    );
  }
}
