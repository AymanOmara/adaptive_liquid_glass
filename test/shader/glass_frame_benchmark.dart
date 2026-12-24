// Times what the shader path runs every frame. Not part of the suite (no
// `_test` suffix); medians, in a debug JIT run, so compare runs back to back:
//
//   flutter test --enable-impeller test/shader/glass_frame_benchmark.dart
//
// Without --enable-impeller the paint rows leave out the shader and filter.
import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/foreground/glass_backdrop_source.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_backdrop.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_backdrop_config.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_frame_uniforms.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_group_frame.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_shape_uniform.dart';
import 'package:adaptive_liquid_glass/src/shader/render_glass_backdrop.dart';
import 'package:adaptive_liquid_glass/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'reference_uniforms.dart';

/// Median microseconds of one [body] call over [rounds] rounds of [calls].
double _time(void Function() body, {int rounds = 61, int calls = 200}) {
  for (var i = 0; i < calls * 10; i++) {
    body();
  }
  final us = <double>[];
  for (var r = 0; r < rounds; r++) {
    final w = Stopwatch()..start();
    for (var i = 0; i < calls; i++) {
      body();
    }
    us.add(w.elapsedMicroseconds / calls);
  }
  us.sort();
  return us[us.length ~/ 2];
}

void _row(String name, double us) =>
    debugPrint('BENCH ${name.padRight(44)} ${us.toStringAsFixed(2)} us');

GlassFrameUniforms _frame(int shapes) => GlassFrameUniforms(
  shapes: [
    for (var i = 0; i < shapes; i++)
      GlassShapeUniform(
        rect: Rect.fromLTWH(10.0 * i, 20, 160, 130),
        radius: 60,
        variant: i.isEven ? GlassVariant.regular : GlassVariant.clear,
        tint: i % 3 == 0 ? const Color(0x80FF8800) : null,
        blurSigma: 3 + i % 4,
      ),
  ],
  devicePixelRatio: 3,
  lightAngle: -2,
  smoothing: 60,
  constants: GlassConstants.standard,
  blurSigma: 3,
);

/// [n] groups in a scroll view, over content that marks its own backdrop.
Widget _page(int n, ScrollController scroll) => MaterialApp(
  home: Stack(
    children: [
      const Positioned.fill(
        child: GlassBackdropSource(child: ColoredBox(color: Colors.white)),
      ),
      SingleChildScrollView(
        controller: scroll,
        child: Column(
          children: [
            for (var i = 0; i < n; i++)
              const LiquidGlass(
                mode: GlassRenderMode.shader,
                child: SizedBox(width: 200, height: 48),
              ),
          ],
        ),
      ),
    ],
  ),
);

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  test('pack uniforms', () {
    for (final n in [1, 4, 24]) {
      final f = _frame(n);
      _row(
        'pack $n shapes, reference',
        _time(() => packGlassUniformsReference(f)),
      );
      _row('pack $n shapes', _time(() => packGlassUniforms(f)));
    }
  });

  testWidgets('frame and paint', (t) async {
    GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
      platform: TargetPlatform.iOS,
      iosMajorVersion: 18,
      reduceTransparency: false,
      shaderSupported: true,
    );
    GlassProgram.instance.debugReset(skipLoad: true);
    if (ui.ImageFilter.isShaderFilterSupported) {
      await t.runAsync(
        () async => GlassProgram.instance.debugProgram =
            await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
      );
    }
    debugPrint(
      'BENCH shader filter: ${ui.ImageFilter.isShaderFilterSupported}',
    );
    const n = 20;
    final scroll = ScrollController();
    await t.pumpWidget(_page(n, scroll));
    await t.pump();
    final groups = t
        .renderObjectList<RenderGlassBackdrop>(find.byType(GlassBackdrop))
        .toList();
    expect(groups, hasLength(n));

    _row(
      'compute $n group frames',
      _time(calls: 20, () {
        for (final g in groups) {
          computeGroupFrame(
            registry: g.registry,
            config: g.config,
            toGlobal: g.getTransformTo(null),
          );
        }
      }),
    );
    void paint() {
      for (final g in groups) {
        g.markNeedsPaint();
      }
      t.binding.rootPipelineOwner.visitChildren((o) => o.flushPaint());
    }

    _row('paint $n groups, nothing moved', _time(calls: 5, paint));
    var turn = 0;
    _row(
      'paint $n groups, uniforms changed',
      _time(calls: 5, () {
        turn++;
        for (final g in groups) {
          g.config = GlassBackdropConfig(
            spacing: g.config.spacing,
            lightAngle: turn.isEven ? -2 : -1,
            devicePixelRatio: g.config.devicePixelRatio,
            constants: g.config.constants,
            brightness: g.config.brightness,
            highContrast: g.config.highContrast,
          );
        }
        paint();
      }),
    );
    var up = false;
    await t.pump();
    final frames = <double>[];
    for (var i = 0; i < 200; i++) {
      scroll.jumpTo((up = !up) ? 1 : 0);
      final w = Stopwatch()..start();
      await t.pump(const Duration(milliseconds: 1));
      frames.add(w.elapsedMicroseconds.toDouble());
    }
    frames.sort();
    _row('scroll frame, $n groups', frames[frames.length ~/ 2]);

    final source = t.renderObject<RenderRepaintBoundary>(
      find.descendant(
        of: find.byType(GlassBackdropSource),
        matching: find.byType(RepaintBoundary),
      ),
    );
    final samples = <double>[];
    await t.runAsync(() async {
      for (var i = 0; i < 21; i++) {
        final w = Stopwatch()..start();
        await Future.wait([
          for (final g in groups)
            sampleLuminance(
              source,
              MatrixUtils.transformRect(
                g.getTransformTo(null),
                Offset.zero & g.size,
              ),
            ),
        ]);
        samples.add(w.elapsedMicroseconds.toDouble());
      }
    });
    samples.sort();
    _row('sample luminance, $n groups', samples[samples.length ~/ 2]);
    await t.pumpWidget(const SizedBox());
  }, variant: ios);
}
