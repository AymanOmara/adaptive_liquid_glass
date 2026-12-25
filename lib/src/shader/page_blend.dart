import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/glass_variant_constants.dart';
import 'glass_frame_uniforms.dart';
import 'glass_shape_uniform.dart';

/// The page laid over glass only where it is darker or lighter than the
/// glass (`GlassVariantConstants.pageBlend`): a second pass right after the
/// glass's own, because that one is only given the blurred page and never
/// sees its own result. Both must share a [BackdropKey], so this one reads
/// the page from before the glass.
class PageBlend {
  const PageBlend._(this.uniforms, this.blendMode);

  /// The pass over the glass of [u], or null if none of it asks for one.
  static PageBlend? of(GlassFrameUniforms u) {
    if (u.opaqueColor != null) return null;
    var blend = 0.0;
    for (final s in u.shapes) {
      final b = u.constants.of(s.variant, u.brightness).pageBlend;
      if (b != 0) blend = b;
    }
    if (blend == 0) return null;
    final c = u.constants;
    return PageBlend._(
      GlassFrameUniforms(
        shapes: [
          for (final s in u.shapes)
            GlassShapeUniform(
              rect: s.rect,
              radius: s.radius,
              variant: s.variant,
              unionId: s.unionId,
              cornerExponent: s.cornerExponent,
              group: s.group,
              smoothing: s.smoothing,
              opacity: s.opacity,
              clip: s.clip,
            ),
        ],
        devicePixelRatio: u.devicePixelRatio,
        lightAngle: u.lightAngle,
        smoothing: u.smoothing,
        constants: c.copyWith(
          regular: _page(c.regular),
          clear: _page(c.clear),
          regularDark: _page(c.regularDark),
          clearDark: _page(c.clearDark),
        ),
        brightness: u.brightness,
        screen: u.screen,
      ),
      blend < 0 ? BlendMode.darken : BlendMode.lighten,
    );
  }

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
        tintStrength: 0,
        saturation: c.pageBlendSaturation,
        dim: 0,
        shadowRadius: 0,
        shadowOpacity: 0,
        glowStrength: 0,
        pageShare: 1 - c.pageBlend.abs(),
        edgeSoftness: c.edgeSoftness,
        capsuleEase: c.capsuleEase,
      );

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
