import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/render_vibrant_blend.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_vibrancy_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

// A tap on another tab must not rebuild the tabs from nothing. The bar's
// growth and the lens, its glow and its shadow come and go on every tap;
// each used to change the shape of the tree under the tabs, so every tab
// (its text, its icon and its vibrancy, whose glyphs are rasterised again)
// was made anew four times a tap, on the frames the lens starts and ends.

void _env(int ios) {
  GlassPlatform.instance.debugEnvironment = GlassEnvironment(
    platform: TargetPlatform.android,
    iosMajorVersion: ios,
    reduceTransparency: false,
    shaderSupported: true,
  );
}

Widget _bar(int selected, ValueChanged<int> onSelected) => LiquidGlassTheme(
  data: const LiquidGlassThemeData(
    defaultMode: GlassRenderMode.shader,
    supportLiquidGlassOnAndroid: true,
  ),
  child: plainHost(
    GlassTabBar(
      mode: GlassRenderMode.shader,
      items: [
        for (var i = 0; i < 5; i++)
          GlassTabBarItem(icon: CupertinoIcons.clock, label: 'Tab$i'),
      ],
      selectedIndex: selected,
      onSelected: onSelected,
    ),
    direction: TextDirection.rtl,
  ),
);

/// Taps Tab3 and back, frame by frame, and expects the tabs drawn at rest
/// (their text and vibrancy) to stay the same render objects throughout.
Future<void> _tapKeepsTabs(WidgetTester t) async {
  var selected = 0;
  late StateSetter setState;
  await t.pumpWidget(
    StatefulBuilder(
      builder: (context, set) {
        setState = set;
        return _bar(selected, (i) => set(() => selected = i));
      },
    ),
  );
  await t.pumpAndSettle();
  Set<RenderObject> resting() => {
    ...t.allRenderObjects.whereType<RenderVibrantBlend>(),
    ...t.allRenderObjects.whereType<RenderParagraph>(),
  };
  final atRest = resting();
  expect(atRest, isNotEmpty);
  for (final target in ['Tab3', 'Tab0']) {
    final g = await t.startGesture(t.getCenter(find.text(target).first));
    for (var frame = 0; frame < 90; frame++) {
      if (frame == 3) await g.up();
      await t.pump(const Duration(microseconds: 8333));
      final now = resting();
      final gone = atRest.difference(now);
      expect(
        gone,
        isEmpty,
        reason:
            'tapping $target, frame $frame: ${gone.length} of the '
            "resting tabs' render objects were replaced",
      );
    }
    await t.pumpAndSettle();
    setState(() {});
  }
  expect(selected, 0);
  expect(resting().containsAll(atRest), isTrue);
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final ios in const [26, 27]) {
    testWidgets('iOS $ios look: a tap rebuilds no tab from nothing', (t) async {
      _env(ios);
      await _tapKeepsTabs(t);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  // With the shaders loaded (after AdaptiveLiquidGlass.initialize), the
  // tabs lie over the lens as content of their own, and the pill and the
  // labels are vibrant. Shader filters need `flutter test --enable-impeller`.
  testWidgets(
    'iOS 27 look with its shaders: a tap rebuilds no tab from nothing',
    (t) async {
      _env(27);
      await t.runAsync(() async {
        GlassProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
          'shaders/liquid_glass.frag',
        );
        TabLensProgram.instance.debugProgram =
            await ui.FragmentProgram.fromAsset('shaders/tab_lens_content.frag');
        TabVibrancyProgram.instance.debugProgram =
            await ui.FragmentProgram.fromAsset('shaders/tab_vibrancy.frag');
      });
      await _tapKeepsTabs(t);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    skip: !ui.ImageFilter.isShaderFilterSupported,
  );
}
