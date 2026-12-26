import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_frame_uniforms.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_shape_uniform.dart';
import 'package:adaptive_liquid_glass/testing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reference_uniforms.dart';

void main() {
  final other = GlassConstants.fromJson({
    'regular': {
      'fillSizeRef': 40.0,
      'fillSizeDrop': 0.2,
      'blurSigma': 7.0,
      'edgeSoftness': 0.5,
      'tintOutline': 1.045,
    },
    'clear': {
      'fillSizeRef': 0.0,
      'quadLensAmountPerHalf': 1.3,
      'quadLensAmountMax': 60.0,
      'quadLensBand': 20.0,
      'quadLensRound': 1.0,
      'lensSpectrum': 2.7,
    },
  });

  List<GlassShapeUniform> shapes(int n, double at) => [
    for (var i = 0; i < n; i++)
      GlassShapeUniform(
        rect: Rect.fromLTWH(at + 9 * i, at, 40.0 + 30 * i, 60),
        radius: 8.0 + i,
        variant: i.isEven ? GlassVariant.regular : GlassVariant.clear,
        tint: i % 3 == 0 ? const Color(0x80FF8800) : null,
        cornerExponent: const [2.0, null, -2.0, null][i % 4],
        group: i ~/ 3,
        smoothing: i % 5 == 0 ? 12 : null,
        opacity: i % 2 == 0 ? 1 : 0.5,
        clip: i % 3 == 1 ? const Rect.fromLTRB(1, 2, 300, 400) : null,
        light: i % 4 == 1 ? 0.7 : 0,
        blurSigma: 2.0 + i % 5,
        blurAspect: i % 2 == 0 ? 1 : 1.3,
      ),
  ];

  const undrawable = [
    GlassShapeUniform(
      rect: Rect.fromLTWH(0, 0, 10, 10),
      radius: 2,
      variant: GlassVariant.identity,
    ),
    GlassShapeUniform(
      rect: Rect.fromLTWH(0, 0, double.nan, 10),
      radius: 2,
      variant: GlassVariant.regular,
    ),
    GlassShapeUniform(
      rect: Rect.zero,
      radius: 2,
      variant: GlassVariant.regular,
    ),
  ];

  // Every set of constants, appearance and pixel ratio in turn, twice, so a
  // kept block that belongs to another frame would show.
  test('packs the floats the plain packer does, frame after frame', () {
    var frames = 0;
    for (var turn = 0; turn < 2; turn++) {
      for (final n in [0, 1, 5, 30]) {
        for (final constants in [GlassConstants.standard, other]) {
          for (final brightness in Brightness.values) {
            for (final dpr in [2.0, 3.0]) {
              for (final full in [false, true]) {
                final u = GlassFrameUniforms(
                  shapes: [...undrawable, ...shapes(n, 10.0 * turn)],
                  devicePixelRatio: dpr,
                  lightAngle: full ? -2 : 1,
                  smoothing: 20 * dpr,
                  constants: constants,
                  brightness: brightness,
                  highContrast: full,
                  opaqueColor: full ? const Color(0xFF123456) : null,
                  touch: full ? const Offset(30, 40) : null,
                  glow: full ? 0.6 : 0,
                  blurSigma: 2,
                  blurAspect: full ? 1.2 : 1,
                );
                expect(packGlassUniforms(u), packGlassUniformsReference(u));
                frames++;
              }
            }
          }
        }
      }
    }
    expect(frames, 128);
  });

  test('a packed frame is its own list', () {
    final u = GlassFrameUniforms(
      shapes: shapes(1, 0),
      devicePixelRatio: 3,
      lightAngle: -2,
      smoothing: 60,
      constants: GlassConstants.standard,
    );
    final first = packGlassUniforms(u);
    first.fillRange(0, first.length, 7);
    expect(packGlassUniforms(u), packGlassUniformsReference(u));
  });
}
