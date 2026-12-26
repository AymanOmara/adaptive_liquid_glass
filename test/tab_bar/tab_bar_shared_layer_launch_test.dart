import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_backdrop.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/shader/render_glass_backdrop.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// The shader tab bar on Android draws through the route's shared glass
// layer. A bar that is not painted when the layer first paints (its page
// still hidden or faded out behind a launch screen) must have its glass,
// and its tabs, drawn as soon as it shows, without a touch.

void _android27() {
  GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
    platform: TargetPlatform.android,
    iosMajorVersion: 27,
    reduceTransparency: false,
    shaderSupported: true,
  );
}

class _Tabs extends StatefulWidget {
  const _Tabs();

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    extendBody: true,
    body: IndexedStack(
      index: _tab,
      children: [
        for (var p = 0; p < 5; p++)
          ListView(children: [for (var i = 0; i < 40; i++) Text('p$p $i')]),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: GlassTabBar(
        mode: GlassRenderMode.shader,
        items: [
          for (var p = 0; p < 5; p++)
            GlassTabBarItem(icon: CupertinoIcons.clock, label: 'T$p'),
        ],
        selectedIndex: _tab,
        onSelected: (i) => setState(() => _tab = i),
      ),
    ),
  );
}

Widget _app(Widget home) => LiquidGlassTheme(
  data: const LiquidGlassThemeData(
    defaultMode: GlassRenderMode.shader,
    supportLiquidGlassOnAndroid: true,
  ),
  child: MaterialApp(
    builder: (context, child) =>
        Directionality(textDirection: TextDirection.rtl, child: child!),
    home: home,
  ),
);

/// What the shared layer drew last time it painted: whether the bar's
/// glass is in a pass, and how many of the bar's deferred contents (the
/// tabs over the glass) composited.
({bool glass, int content, int contents}) _drawn(WidgetTester t) {
  final all = t
      .renderObjectList<RenderGlassBackdrop>(
        find.byType(GlassBackdrop, skipOffstage: false),
      )
      .toList();
  final bar = all.singleWhere((b) => b.registry.entries.isNotEmpty);
  final plan = bar.sharedLayer!.debugLastPlan!;
  final contents = all.where((b) => b.registry.entries.isEmpty).toList();
  return (
    glass: plan.any((s) => s.passes.any((p) => p.groups.contains(bar))),
    content: contents
        .where((c) => plan.any((s) => s.groups.contains(c)))
        .length,
    contents: contents.length,
  );
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  Future<void> loadShaders(WidgetTester t) => t.runAsync(() async {
    // As after AdaptiveLiquidGlass.initialize(): the tabs then lie over
    // the bar's glass as content of their own.
    GlassProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
      'shaders/liquid_glass.frag',
    );
    TabLensProgram.instance.debugProgram = await ui.FragmentProgram.fromAsset(
      'shaders/tab_lens_content.frag',
    );
  });

  testWidgets('a bar shown after launch draws its glass at once', (t) async {
    _android27();
    await loadShaders(t);
    final ready = ValueNotifier(false);
    addTearDown(ready.dispose);
    await t.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: ready,
          builder: (_, shown, child) => Stack(
            children: [
              Offstage(offstage: !shown, child: child),
              if (!shown) const ColoredBox(color: Color(0xFFFFFFFF)),
            ],
          ),
          child: const _Tabs(),
        ),
      ),
    );
    await t.pumpAndSettle();
    ready.value = true;
    // The frame that shows the bar, then the layer's own (one frame late,
    // as for a group that moves).
    await t.pump();
    await t.pump();
    final d = _drawn(t);
    expect(d.glass, isTrue);
    expect(d.contents, greaterThan(0));
    expect(d.content, d.contents);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a bar faded in from nothing draws its glass at once', (t) async {
    _android27();
    await loadShaders(t);
    final fade = AnimationController(
      vsync: const TestVSync(),
      duration: const Duration(milliseconds: 300),
    );
    addTearDown(fade.dispose);
    await t.pumpWidget(
      _app(FadeTransition(opacity: fade, child: const _Tabs())),
    );
    await t.pump();
    fade.forward();
    await t.pump();
    await t.pump(const Duration(milliseconds: 8));
    await t.pump(const Duration(milliseconds: 8));
    final d = _drawn(t);
    expect(d.glass, isTrue);
    expect(d.content, d.contents);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('a bar on screen from the first frame keeps its glass', (
    t,
  ) async {
    _android27();
    await loadShaders(t);
    await t.pumpWidget(_app(const _Tabs()));
    expect(_drawn(t).glass, isTrue);
    await t.pumpAndSettle();
    final d = _drawn(t);
    expect(d.glass, isTrue);
    expect(d.content, d.contents);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
