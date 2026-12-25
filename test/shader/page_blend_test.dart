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

GlassConstants _constants(double blend) {
  final base = GlassConstants.standard;
  GlassVariantConstants of(GlassVariantConstants c) =>
      GlassVariantConstants.fromJson({
        ...c.toJson(),
        'pageBlend': blend,
        'pageBlendSaturation': 1.5,
      }, c);
  return base.copyWith(
    regular: of(base.regular),
    regularDark: of(base.regularDark),
  );
}

GlassFrameUniforms _uniforms(double blend) => GlassFrameUniforms(
  shapes: [
    const GlassShapeUniform(
      rect: Rect.fromLTWH(0, 0, 90, 40),
      radius: 20,
      variant: GlassVariant.regular,
    ),
  ],
  devicePixelRatio: 3,
  lightAngle: 0,
  smoothing: 0,
  constants: _constants(blend),
  brightness: Brightness.light,
);

void main() {
  tearDown(() {
    GlassPlatform.instance.debugReset();
    GlassProgram.instance.debugReset();
  });

  test('no second pass unless the constants ask for one', () {
    expect(PageBlend.of(_uniforms(0)), isNull);
  });

  test('the sign picks darker or lighter, the size the share', () {
    for (final (blend, mode) in [
      (-0.25, BlendMode.darken),
      (0.25, BlendMode.lighten),
    ]) {
      final pass = PageBlend.of(_uniforms(blend))!;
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
