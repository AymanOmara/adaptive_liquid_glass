import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/core/glass_variant_constants.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/capsule_clipper.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_content.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

void env({required int ios, bool shader = true}) {
  GlassPlatform.instance.debugEnvironment = GlassEnvironment(
    platform: TargetPlatform.iOS,
    iosMajorVersion: ios,
    reduceTransparency: false,
    shaderSupported: shader,
  );
}

Widget bar() => plainHost(
  GlassTabBar(
    items: const [
      GlassTabBarItem(icon: CupertinoIcons.clock, label: 'History'),
      GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
    ],
    selectedIndex: 0,
    onSelected: (_) {},
  ),
);

Finder get lens => find.byWidgetPredicate(
  (w) => w is LiquidGlass && w.glass?.variant == GlassVariant.clear,
);

Future<TestGesture> hold(WidgetTester t) async {
  final g = await t.startGesture(t.getCenter(find.text('History')));
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 16));
  }
  return g;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  test('the lens glass bends the backdrop outward, unfrosted', () {
    for (final c in [tabLensLight, tabLensDark]) {
      // iOS squeezes what borders the lens into its rim band: an outward,
      // continuous bend.
      expect(c.lensStrength, greaterThan(0));
      // Mostly along the long sides: the round ends bend less.
      expect(c.lensVertical, greaterThan(0));
      // Only a light blur, after the bend (it averages the squeezed band).
      expect(c.frostWideSigma, 0);
      expect(c.postBlurShare, greaterThanOrEqualTo(0.9));
      expect(c.blurSigma, lessThan(1));
    }
  });

  test('the tinted tabs bend inward, softly, towards the lens ends', () {
    expect(tabLensContentStrength, lessThan(0));
    expect(tabLensContentBlur, greaterThan(0));
    expect(tabLensContentDispersion, isNot(0));
  });

  testWidgets('the lens content shows its fallback until the shader loads', (
    t,
  ) async {
    await t.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: TabLensContent(
          box: Size(100, 50),
          lens: Rect.fromLTWH(10, 5, 60, 40),
          fallback: Text('fallback'),
          child: SizedBox(),
        ),
      ),
    );
    expect(find.text('fallback'), findsOneWidget);
  });

  testWidgets('on iOS 26 the lens is shader glass over the native bar', (
    t,
  ) async {
    env(ios: 26);
    await t.pumpWidget(bar());
    final g = await hold(t);
    expect(t.widget<LiquidGlass>(lens).mode, GlassRenderMode.shader);
    final theme = LiquidGlassTheme.of(t.element(lens));
    // The tab lens's glass, refracting only the bar it overhangs.
    final inset = theme.constants.clear.backdropInset;
    expect(inset, greaterThan(0));
    expect(
      theme.constants.clear,
      GlassVariantConstants.fromJson({
        'backdropInset': inset,
        'backdropReach': tabLensBackdropReach,
      }, tabLensLight),
    );
    expect(
      theme.constants.clearDark,
      GlassVariantConstants.fromJson({
        'backdropInset': inset,
        'backdropReach': tabLensBackdropReach,
      }, tabLensDark),
    );
    // The bar is shader glass too, so the lens can refract it (native glass
    // is invisible to the shader).
    final barGlass = t
        .widgetList<LiquidGlass>(find.byType(LiquidGlass))
        .firstWhere((w) => w.glass != Glass.clear);
    expect(barGlass.mode, GlassRenderMode.shader);
    // UIKit's bar is flat dark glass with an even rim (Kept over black).
    final barTheme = LiquidGlassTheme.of(t.element(find.byWidget(barGlass)));
    for (final v in [
      barTheme.constants.regular,
      barTheme.constants.regularDark,
    ]) {
      expect(v.toneLift, 0);
      expect(v.rimIntensity, 0);
      expect(v.rimMix, greaterThan(0));
    }
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('the lens magnifies each tab about its own centre', (t) async {
    // iOS keeps a tab at the lens's rim in view; magnifying about the lens
    // centre would push it out past the rim.
    env(ios: 26);
    await t.pumpWidget(bar());
    final g = await hold(t);
    final xs = find
        .text('Settings')
        .evaluate()
        .map((e) => t.getCenter(find.byElementPredicate((x) => x == e)).dx)
        .toList();
    expect(xs.length, 2, reason: 'the tab and its copy under the lens');
    expect(xs[0], closeTo(xs[1], 0.5));
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('the lens moves on every frame of a drag, between touches', (
    t,
  ) async {
    // Touches arrive every ~4 frames; restarting the follow spring on each
    // left the lens standing still for a frame (a visible stutter).
    env(ios: 26);
    await t.pumpWidget(bar());
    final g = await hold(t);
    double lensX() => t.getCenter(lens).dx;
    final xs = <double>[];
    for (var move = 0; move < 4; move++) {
      await g.moveBy(const Offset(12, 0));
      for (var f = 0; f < 4; f++) {
        await t.pump(const Duration(milliseconds: 16));
        xs.add(lensX());
      }
    }
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1] + 0.05), reason: 'frame $i of $xs');
    }
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('an explicit mode wins for the bar', (t) async {
    env(ios: 26);
    await t.pumpWidget(
      plainHost(
        GlassTabBar(
          mode: GlassRenderMode.native,
          items: const [
            GlassTabBarItem(icon: CupertinoIcons.clock, label: 'History'),
            GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ),
    );
    final barGlass = t
        .widgetList<LiquidGlass>(find.byType(LiquidGlass))
        .firstWhere((w) => w.glass != Glass.clear);
    expect(barGlass.mode, GlassRenderMode.native);
  }, variant: ios);

  testWidgets('a bar asked for native glass holds a native lens', (t) async {
    // The shader cannot see native glass: a shader lens over the native bar
    // drew a black capsule.
    env(ios: 26);
    await t.pumpWidget(
      plainHost(
        GlassTabBar(
          mode: GlassRenderMode.native,
          items: const [
            GlassTabBarItem(icon: CupertinoIcons.clock, label: 'History'),
            GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
          ],
          selectedIndex: 0,
          onSelected: (_) {},
        ),
      ),
    );
    final g = await hold(t);
    expect(t.widget<LiquidGlass>(lens).mode, GlassRenderMode.native);
    expect(find.byType(TabLensContent), findsNothing);
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('the shader lens bends a full copy; no sharp overlay needed', (
    t,
  ) async {
    env(ios: 26);
    await t.pumpWidget(bar());
    final g = await hold(t);
    expect(
      find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.byType(ShaderMask),
      ),
      findsNothing,
    );
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('without shader support the lens keeps the native approach', (
    t,
  ) async {
    env(ios: 26, shader: false);
    await t.pumpWidget(bar());
    final g = await hold(t);
    expect(t.widget<LiquidGlass>(lens).mode, isNull);
    // No tinted copy under native glass (it smeared it into a halo).
    expect(
      find.byWidgetPredicate(
        (w) => w is ClipPath && w.clipper is CapsuleClipper,
      ),
      findsNothing,
    );
    await g.up();
    await t.pumpAndSettle();
  }, variant: ios);
}
