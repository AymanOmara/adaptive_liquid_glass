import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/render_vibrant_blend.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_vibrancy_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

// What a tap costs on each of its frames, beyond what moves.

void _env(int ios) {
  GlassPlatform.instance.debugEnvironment = GlassEnvironment(
    platform: TargetPlatform.android,
    iosMajorVersion: ios,
    reduceTransparency: false,
    shaderSupported: true,
  );
}

Future<void> _loadShaders(WidgetTester t) => t.runAsync(() async {
  GlassProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
    'shaders/liquid_glass.frag',
  );
  TabLensProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
    'shaders/tab_lens_content.frag',
  );
  TabVibrancyProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
    'shaders/tab_vibrancy.frag',
  );
});

Future<void> _pumpBar(WidgetTester t) async {
  var selected = 0;
  await t.pumpWidget(
    LiquidGlassTheme(
      data: const LiquidGlassThemeData(
        defaultMode: GlassRenderMode.shader,
        supportLiquidGlassOnAndroid: true,
      ),
      child: StatefulBuilder(
        builder: (context, setState) => plainHost(
          GlassTabBar(
            mode: GlassRenderMode.shader,
            items: [
              for (var i = 0; i < 5; i++)
                GlassTabBarItem(icon: CupertinoIcons.clock, label: 'Tab$i'),
            ],
            selectedIndex: selected,
            onSelected: (i) => setState(() => selected = i),
          ),
          direction: TextDirection.rtl,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// A quick tap on Tab3, frame by frame at 120 Hz, calling [onFrame] after
/// each frame.
Future<void> _tap(WidgetTester t, void Function(int frame) onFrame) async {
  final g = await t.startGesture(t.getCenter(find.text('Tab3').first));
  for (var frame = 0; frame < 90; frame++) {
    if (frame == 3) await g.up();
    await t.pump(const Duration(microseconds: 8333));
    onFrame(frame);
  }
  await t.pumpAndSettle();
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // Each frame of a tap used to build every tab anew (its text, icon,
  // vibrancy and semantics) in each copy of the row, though most frames
  // change none of them: only the bar's growth, the lens and the pill move.
  for (final ios in const [26, 27]) {
    testWidgets('iOS $ios look: a tap rebuilds a tab only when it changes', (
      t,
    ) async {
      _env(ios);
      await _pumpBar(t);
      final labels = [
        for (final e in find.text('Tab1').evaluate()) e,
        for (final e in find.text('Tab4').evaluate()) e,
      ];
      expect(labels, isNotEmpty);
      final last = {for (final e in labels) e: e.widget};
      final rebuilds = {for (final e in labels) e: 0};
      await _tap(t, (_) {
        for (final e in labels) {
          if (!identical(e.widget, last[e])) {
            rebuilds[e] = rebuilds[e]! + 1;
            last[e] = e.widget;
          }
        }
      });
      // Tab1 and Tab4 are neither tapped nor left: their look changes only
      // as the lens's tint passes, a few times a tap.
      for (final n in rebuilds.values) {
        expect(n, lessThanOrEqualTo(6));
      }
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  }

  // The lens's copy of the tabs used a new fragment shader on every frame,
  // each kept alive until the garbage collector freed it.
  testWidgets(
    'iOS 27 look: the lens keeps one shader through a tap',
    (t) async {
      _env(27);
      await _loadShaders(t);
      await _pumpBar(t);
      final shaders = <String>{};
      var frames = 0;
      await _tap(t, (_) {
        for (final b in t.allRenderObjects.whereType<RenderVibrantBlend>()) {
          final f = b.filter;
          if (f == null) continue;
          frames++;
          shaders.add(f.toString());
        }
      });
      expect(frames, greaterThan(10));
      expect(shaders, hasLength(1));
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    skip: !ui.ImageFilter.isShaderFilterSupported,
  );
}
