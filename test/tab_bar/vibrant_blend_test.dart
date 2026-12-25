import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/render_vibrant_blend.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_vibrancy_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/vibrancy_kind.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/vibrant_blend.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart' show ImageFilterLayer;
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';
import 'shader_lens_test.dart' show bar, env, hold;

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Widget _bar(GlassRenderMode mode) => GlassTabBar(
  items: const [
    GlassTabBarItem(icon: CupertinoIcons.house_fill, label: 'Home'),
    GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
  ],
  selectedIndex: 0,
  onSelected: (_) {},
  mode: mode,
);

void main() {
  setUp(() {
    GlassProgram.instance.debugReset(skipLoad: true);
    GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
      platform: TargetPlatform.iOS,
      iosMajorVersion: 26,
      reduceTransparency: false,
      shaderSupported: true,
    );
  });
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('shader glass: labels are vibrant, the tint as tinted', (
    t,
  ) async {
    await t.pumpWidget(plainHost(_bar(GlassRenderMode.shader)));
    final blends = t
        .renderObjectList<RenderVibrantBlend>(find.byType(VibrantBlend))
        .toList();
    expect(blends.where((b) => b.enabled), hasLength(2));
    expect(
      blends.where((b) => b.enabled && b.kind == VibrancyKind.tint),
      hasLength(1),
    );
    expect(blends.any((b) => b.enabled && b.child!.needsCompositing), isFalse);
  }, variant: _ios);

  testWidgets('repaints when a scroll moves it', (t) async {
    // The shader finds the glyphs at a screen position set at paint time;
    // a viewport scrolling moves the glyphs without repainting them, so the
    // blend would read an empty spot (labels gone after scrolling).
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      plainHost(
        SizedBox(
          height: 300,
          child: ListView(
            controller: controller,
            children: const [
              SizedBox(height: 100),
              RepaintBoundary(child: VibrantBlend(child: Text('label'))),
              SizedBox(height: 1000),
            ],
          ),
        ),
      ),
    );
    final blend = t.renderObject<RenderVibrantBlend>(find.byType(VibrantBlend));
    expect(blend.debugNeedsPaint, isFalse);
    controller.jumpTo(10);
    expect(blend.debugNeedsPaint, isTrue);
    await t.pump();
    expect(blend.debugNeedsPaint, isFalse);
  }, variant: _ios);

  testWidgets('the glyphs keep to a scaled box (the held bar)', (t) async {
    // The held bar grows its tabs with a Transform: the shader draws the
    // glyphs at a screen rect, which must grow with them.
    await t.pumpWidget(
      plainHost(
        Center(
          child: Transform.scale(
            scaleX: 1.5,
            scaleY: 2,
            child: const VibrantBlend(child: SizedBox(width: 60, height: 40)),
          ),
        ),
      ),
    );
    final blend = t.renderObject<RenderVibrantBlend>(find.byType(VibrantBlend));
    final centre = t.getCenter(find.byType(VibrantBlend));
    // The image is padded by the shortest side (40) on every edge.
    expect(
      blend.glyphBoxOnScreen,
      Rect.fromCenter(
        center: centre * blend.devicePixelRatio,
        width: (60 + 80) * 1.5 * blend.devicePixelRatio,
        height: (40 + 80) * 2 * blend.devicePixelRatio,
      ),
    );
  }, variant: _ios);

  testWidgets('a filtered blend keeps its filter while painting plain', (
    t,
  ) async {
    // The tab lens's content: until the vibrancy shader is loaded it is
    // refracted all the same.
    await t.pumpWidget(
      plainHost(
        Center(
          child: VibrantBlend(
            filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
            child: const SizedBox(width: 60, height: 40),
          ),
        ),
      ),
    );
    expect(t.layers.whereType<ImageFilterLayer>(), hasLength(1));
    // Its child fills the filter's box: no room is added around it.
    final blend = t.renderObject<RenderVibrantBlend>(find.byType(VibrantBlend));
    expect(
      blend.glyphBoxOnScreen.size,
      const Size(60, 40) * blend.devicePixelRatio,
    );
  }, variant: _ios);

  // Runs under `flutter test --enable-impeller`; shader filters need it.
  for (final (ios, filtered) in const [(27, 1), (26, 0)]) {
    testWidgets(
      'iOS $ios: held tabs under the lens, $filtered vibrant',
      (t) async {
        // iOS 27 lightens the held tab's tint with the glass behind it, as
        // at rest; iOS 26 keeps it flat.
        env(ios: ios);
        await t.runAsync(() async {
          TabLensProgram.instance.debugProgram = await ui
              .FragmentProgram.fromAsset('shaders/tab_lens_content.frag');
          TabVibrancyProgram.instance.debugProgram =
              await ui.FragmentProgram.fromAsset('shaders/tab_vibrancy.frag');
        });
        await t.pumpWidget(bar());
        final g = await hold(t);
        final held = t
            .renderObjectList<RenderVibrantBlend>(find.byType(VibrantBlend))
            .where((b) => b.enabled && b.filter != null);
        expect(held, hasLength(filtered));
        for (final b in held) {
          expect(b.kind, VibrancyKind.tint);
          // Else it would paint plain.
          expect(b.child!.needsCompositing, isFalse);
        }
        await g.up();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
      variant: _ios,
      skip: !ui.ImageFilter.isShaderFilterSupported,
    );
  }

  testWidgets('native glass: no blend', (t) async {
    await t.pumpWidget(plainHost(_bar(GlassRenderMode.native)));
    expect(
      t
          .renderObjectList<RenderVibrantBlend>(find.byType(VibrantBlend))
          .where((b) => b.enabled),
      isEmpty,
    );
  }, variant: _ios);
}
