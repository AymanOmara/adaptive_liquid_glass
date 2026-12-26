import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_constants.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/core/glass_variant_constants.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_frame_uniforms.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_shape_uniform.dart';
import 'package:adaptive_liquid_glass/src/shader/page_blend.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

GlassConstants _constants(
  double blend, [
  Map<String, Object?> more = const {},
]) {
  final base = GlassConstants.standard;
  GlassVariantConstants of(GlassVariantConstants c) =>
      GlassVariantConstants.fromJson({
        ...c.toJson(),
        'pageBlend': blend,
        'pageBlendSaturation': 1.5,
        ...more,
      }, c);
  return base.copyWith(
    regular: of(base.regular),
    regularDark: of(base.regularDark),
  );
}

GlassFrameUniforms _uniforms(
  double blend, {
  Map<String, Object?> more = const {},
  double height = 40,
  Color? tint,
}) => GlassFrameUniforms(
  shapes: [
    GlassShapeUniform(
      rect: Rect.fromLTWH(0, 0, 90, height),
      radius: 20,
      variant: GlassVariant.regular,
      tint: tint,
    ),
  ],
  devicePixelRatio: 3,
  lightAngle: 0,
  smoothing: 0,
  constants: _constants(blend, more),
  brightness: Brightness.light,
);

void main() {
  tearDown(() {
    GlassPlatform.instance.debugReset();
    GlassProgram.instance.debugReset();
  });

  test('no second pass unless the constants ask for one', () {
    expect(PageBlend.of(_uniforms(0)), isEmpty);
  });

  test('the sign picks darker or lighter, the size the share', () {
    for (final (blend, mode) in [
      (-0.25, BlendMode.darken),
      (0.25, BlendMode.lighten),
    ]) {
      final pass = PageBlend.of(_uniforms(blend)).single;
      expect(pass.blendMode, mode);
      final c = pass.uniforms.constants.regular;
      expect(c.pageShare, 0.75);
      expect(c.saturation, 1.5);
      expect(c.fillOpacity, 0);
      expect(c.rimIntensity, 0);
      expect(c.lensStrength, isNegative, reason: 'bent inward');
      expect(pass.uniforms.shapes.single.rect, _uniforms(0).shapes.single.rect);
    }
  });

  test('the page fades out on large glass', () {
    // 90 x 40 px at 3x: half the shorter side is 6.7 pt.
    double? share(double lo, double hi) => PageBlend.of(
      _uniforms(0.25, more: {'pageBlendSizeLo': lo, 'pageBlendSizeHi': hi}),
    ).firstOrNull?.uniforms.shapes.single.opacity;
    expect(share(10, 20), 1);
    expect(share(0, 40 / 3), closeTo(0.5, 1e-6));
    expect(share(1, 5), isNull);
  });

  test('the page is tinted like the glass', () {
    const tint = Color(0x990A84FF);
    final u = _uniforms(0.25, tint: tint);
    final pass = PageBlend.of(u).single.uniforms;
    expect(pass.shapes.single.tint, tint);
    expect(
      pass.constants.regular.tintStrength,
      u.constants.regular.tintStrength,
    );
  });

  test('the nearly sharp copy keeps the glass and covers its share', () {
    final u = _uniforms(
      0,
      more: {
        'pageMix': 0.25,
        'pageBlendSigma': 0.5,
        'outline': 0.2,
        'tintOutline': 1.0,
      },
    );
    final pass = PageBlend.of(u).single;
    expect(pass.blendMode, BlendMode.srcOver);
    final c = pass.uniforms.constants.regular;
    expect(c.pageShare, 0.75);
    expect(c.toneKnots, u.constants.regular.toneKnots);
    expect(c.rimIntensity, u.constants.regular.rimIntensity);
    expect((c.outline, c.tintOutline), (0, 0));
    expect(c.shadowOpacity, 0);
    expect(pass.uniforms.shapes.single.blurSigma, 0.5);
    expect(
      PageBlend.of(u).single.uniforms.constants,
      same(pass.uniforms.constants),
      reason: 'not rebuilt every frame',
    );
  });

  test('the copy is drawn before the page', () {
    // Lighten and darken overwrite the saved page where the GPU cannot read
    // its own target, so a copy after them would show the glass again.
    final passes = PageBlend.of(_uniforms(-0.25, more: {'pageMix': 0.25}));
    expect(
      [for (final p in passes) p.blendMode],
      [BlendMode.srcOver, BlendMode.darken],
    );
  });

  test('both passes bend along the curve of the glass', () {
    for (final share in ['pageBlend', 'pageMix']) {
      final u = _uniforms(
        0,
        more: {share: 0.25, 'quadLensBand': 20.0, 'quadLensRound': 1.0},
      );
      final c = PageBlend.of(u).single.uniforms.constants.regular;
      expect(c.quadLensRound, 1, reason: share);
    }
  });

  test('constants with another blend are not equal', () {
    expect(_constants(0.25), isNot(_constants(-0.25)));
    expect(_constants(0.25), _constants(0.25));
  });

  // Runs under `flutter test --enable-impeller`; shader filters need it.
  testWidgets(
    'the second pass follows the glass and reads the same page',
    (t) async {
      GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
        platform: TargetPlatform.iOS,
        iosMajorVersion: 18,
        reduceTransparency: false,
        shaderSupported: true,
      );
      GlassProgram.instance.debugReset(skipLoad: true);
      await t.runAsync(
        () async => GlassProgram.instance.debugProgram =
            await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
      );
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData.fromView(t.view),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LiquidGlassTheme(
              data: LiquidGlassThemeData(constants: _constants(-0.25)),
              child: const Center(
                child: LiquidGlass(
                  mode: GlassRenderMode.shader,
                  child: SizedBox(width: 90, height: 40),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      final passes = t.layers.whereType<BackdropFilterLayer>().toList();
      expect(passes.map((l) => l.blendMode), [
        BlendMode.srcOver,
        BlendMode.darken,
      ]);
      expect(passes.first.backdropKey, isNotNull);
      expect(passes.last.backdropKey, passes.first.backdropKey);
      await t.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    skip: !ui.ImageFilter.isShaderFilterSupported,
  );
}
