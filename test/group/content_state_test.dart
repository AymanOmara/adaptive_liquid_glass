import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/group/glass_group_scope.dart';
import 'package:adaptive_liquid_glass/src/group/glass_member_rendering.dart';
import 'package:adaptive_liquid_glass/src/layer/glass_layer.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

/// Content whose State must survive whatever the glass does.
class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  Widget build(BuildContext context) => const SizedBox(width: 56, height: 56);
}

GlassMemberRendering _rendering(WidgetTester t) => t
    .element(find.byType(_Probe))
    .getInheritedWidgetOfExactType<GlassGroupScope>()!
    .rendering;

GlassEnvironment _env(TargetPlatform platform, {bool shaderSupported = true}) =>
    GlassEnvironment(
      platform: platform,
      iosMajorVersion: platform == TargetPlatform.iOS ? 18 : null,
      reduceTransparency: false,
      shaderSupported: shaderSupported,
    );

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() {
    GlassSharedLayer.debugEnabled = null;
    GlassPlatform.instance.debugReset();
  });

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);

  testWidgets('content keeps its state at the first backdrop sample', (
    t,
  ) async {
    GlassPlatform.instance.debugEnvironment = _env(TargetPlatform.iOS);
    await t.pumpWidget(
      host(
        const Stack(
          children: [
            Positioned.fill(
              child: GlassBackdropSource(
                child: ColoredBox(color: Color(0xFF000000)),
              ),
            ),
            Center(child: LiquidGlass(child: _Probe())),
          ],
        ),
      ),
    );
    final before = t.state(find.byType(_Probe));
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(milliseconds: 300));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
    }
    await t.pump();
    expect(
      GlassForeground.backgroundBrightnessOf(t.element(find.byType(_Probe))),
      Brightness.dark,
    );
    expect(t.state(find.byType(_Probe)), same(before));
    await t.pumpWidget(const SizedBox());
  }, variant: ios);

  testWidgets('content keeps its state at a shader budget promotion', (
    t,
  ) async {
    GlassSharedLayer.debugEnabled = false;
    GlassPlatform.instance.debugEnvironment = _env(TargetPlatform.android);
    Widget tree({required bool first}) => host(
      LiquidGlassTheme(
        data: const LiquidGlassThemeData(
          supportLiquidGlassOnAndroid: true,
          androidShaderBudget: 1,
        ),
        child: Column(
          children: [
            if (first)
              const LiquidGlass(
                key: ValueKey('a'),
                child: SizedBox(width: 40, height: 40),
              ),
            const LiquidGlass(
              key: ValueKey('b'),
              glassId: 'b',
              child: _Probe(),
            ),
          ],
        ),
      ),
    );
    await t.pumpWidget(tree(first: true));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.degraded);
    final before = t.state(find.byType(_Probe));
    await t.pumpWidget(tree(first: false));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.backdrop);
    expect(t.state(find.byType(_Probe)), same(before));
  }, variant: android);

  testWidgets('content keeps its state between native and shader glass', (
    t,
  ) async {
    iosEnv();
    mockNative(t);
    Widget tree({required double bottom}) => host(
      Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LiquidGlassTheme(
              data: LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
              child: LiquidGlass(child: SizedBox(height: 60, width: 400)),
            ),
          ),
          Positioned(
            left: 150,
            bottom: bottom,
            // Not const: the group measures what it covers when it builds.
            // ignore: prefer_const_constructors
            child: GlassGroup(
              child: const LiquidGlass(glassId: 'p', child: _Probe()),
            ),
          ),
        ],
      ),
    );
    await t.pumpWidget(tree(bottom: 200));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.native);
    final before = t.state(find.byType(_Probe));
    await t.pumpWidget(tree(bottom: 30));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.backdrop);
    expect(t.state(find.byType(_Probe)), same(before));
    await t.pumpWidget(tree(bottom: 200));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.native);
    expect(t.state(find.byType(_Probe)), same(before));
    // The member stayed registered once, unmorphed and with its box.
    final entry = t
        .element(find.byType(_Probe))
        .getInheritedWidgetOfExactType<GlassGroupScope>()!
        .registry
        .entries
        .single;
    expect(entry.box?.attached, isTrue);
    expect(entry.morphRect, isNull);
    expect(entry.contentOpacity.value, 1);
  }, variant: ios);

  testWidgets('content keeps its state across every path, morphs included', (
    t,
  ) async {
    GlassSharedLayer.debugEnabled = false;
    Widget tree(GlassRenderMode mode, {required bool other}) => host(
      GlassGroup(
        mode: mode,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LiquidGlass(glassId: 'p', child: _Probe()),
            if (other)
              const LiquidGlass(
                glassId: 'q',
                child: SizedBox(width: 40, height: 40),
              ),
          ],
        ),
      ),
    );
    void env({required bool shader}) =>
        GlassPlatform.instance.debugEnvironment = _env(
          TargetPlatform.iOS,
          shaderSupported: shader,
        );
    env(shader: true);
    await t.pumpWidget(tree(GlassRenderMode.shader, other: true));
    await t.pumpAndSettle();
    expect(_rendering(t), GlassMemberRendering.backdrop);
    final before = t.state(find.byType(_Probe));

    // Switch while the removed neighbour is still a ghost.
    await t.pumpWidget(tree(GlassRenderMode.shader, other: false));
    await t.pump(const Duration(milliseconds: 50));
    env(shader: false);
    await t.pump();
    expect(t.takeException(), isNull);
    expect(_rendering(t), GlassMemberRendering.degraded);
    expect(t.state(find.byType(_Probe)), same(before));
    await t.pumpAndSettle();

    env(shader: true);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(_rendering(t), GlassMemberRendering.backdrop);
    expect(t.state(find.byType(_Probe)), same(before));
    final entries = t
        .element(find.byType(_Probe))
        .getInheritedWidgetOfExactType<GlassGroupScope>()!
        .registry
        .entries;
    expect(entries.single.morphRect, isNull);
    expect(entries.single.contentOpacity.value, 1);

    await t.pumpWidget(tree(GlassRenderMode.material, other: false));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(_rendering(t), GlassMemberRendering.material);
    expect(t.state(find.byType(_Probe)), same(before));
  }, variant: ios);
}
