import 'dart:math' as math;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_colors.dart';
import 'package:adaptive_liquid_glass/src/core/glass_constants.dart';
import 'package:adaptive_liquid_glass/src/core/glass_variant_constants.dart';
import 'package:adaptive_liquid_glass/src/group/glass_content_fill.dart';
import 'package:adaptive_liquid_glass/src/group/glass_content_glyphs.dart';
import 'package:adaptive_liquid_glass/src/group/glass_fill_style.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/bar_shadow.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_ios27.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/vibrancy_kind.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/vibrancy_tone.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';
import 'shader_lens_test.dart' as held;
import 'shader_lens_test.dart' show env;

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Future<void> _pump(
  WidgetTester t, {
  Brightness brightness = Brightness.light,
  GlassRenderMode mode = GlassRenderMode.shader,
}) => t.pumpWidget(
  plainHost(
    CupertinoTheme(
      data: CupertinoThemeData(brightness: brightness),
      child: GlassTabBar(
        items: const [
          GlassTabBarItem(icon: CupertinoIcons.clock, label: 'History'),
          GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
        ],
        selectedIndex: 0,
        onSelected: (_) {},
        mode: mode,
      ),
    ),
  ),
);

LiquidGlassThemeData _theme(WidgetTester t) =>
    LiquidGlassTheme.of(t.element(find.byType(LiquidGlass).first));

BarShadow _shadow(WidgetTester t) =>
    t
            .widget<CustomPaint>(
              find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is BarShadow,
              ),
            )
            .painter!
        as BarShadow;

int? _ink(WidgetTester t, String label) => t
    .widgetList<RichText>(
      find.descendant(
        of: find.text(label).first,
        matching: find.byType(RichText),
      ),
    )
    .first
    .text
    .style
    ?.color
    ?.toARGB32();

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('iOS 27: the shader bar takes the iOS 27 glass', (t) async {
    env(ios: 27);
    await _pump(t);
    final c = _theme(t).constants;
    // The page shows only bent and softened, as text at the bar's edge does
    // on Apple's: never a second, straight and sharp copy of it.
    for (final glass in [c.regular, c.regularDark]) {
      expect(glass.pageShare, 0);
      expect(glass.pageBlendSigma, greaterThanOrEqualTo(0.5));
    }
    expect(c.regular.pageMix, 0.09);
    expect(c.regularDark.pageMix, 0);
    // Light glass takes the page where it is lighter, dark where darker.
    expect(c.regular.pageBlend, 0.371);
    expect(c.regularDark.pageBlend, -0.28);
    expect(c.regular.fillOpacity, 0.4);
    expect(c.regularDark.fillOpacity, 0.3);
    expect(_theme(t).lightAngle, TabBarIos27.lightAngle);
  }, variant: _ios);

  for (final ios in [18, 26]) {
    testWidgets('iOS $ios keeps the iOS 26 bar', (t) async {
      env(ios: ios);
      await _pump(t);
      final c = _theme(t).constants;
      expect(c.regular.pageShare, 0);
      expect(c.regular.pageBlend, 0);
      expect(c.regularDark.pageBlend, 0);
      expect(c.regular.pageMix, 0);
      expect(c.regularDark.pageMix, 0);
      expect(c.regular.fillOpacity, 0.7);
      expect(c.regularDark.fillOpacity, 0.7);
      expect(_theme(t).lightAngle, const LiquidGlassThemeData().lightAngle);
      expect(_shadow(t).opacity, TabBarMetrics.shadowOpacity);
      expect(_shadow(t).outline, 0);
      expect(_shadow(t).outlineEnds, 0);
      expect(_shadow(t).outlineSoft, 0);
      expect(_shadow(t).outlineSoftEnds, 0);
      expect(_shadow(t).eased, isFalse);
      expect(c.regular.capsuleEase, 0);
      expect(c.regular.edgeSoftness, 0.75);
      expect(_ink(t, 'History'), GlassColors.tabBarSelected.color.toARGB32());
      expect(_ink(t, 'Settings'), GlassColors.tabBarLabel.color.toARGB32());
      expect(vibrancyTone(VibrancyKind.pill, dark: false), (
        TabBarMetrics.pillVibrancyScale,
        TabBarMetrics.pillVibrancyGamma,
        0,
        2,
      ));
      expect(vibrancyTone(VibrancyKind.tint, dark: true).$4, 1);
    }, variant: _ios);
  }

  testWidgets('iOS 27: fainter shadow, an outline and solid labels', (t) async {
    env(ios: 27);
    await _pump(t);
    expect(_shadow(t).opacity, lessThan(TabBarMetrics.shadowOpacity));
    expect(_shadow(t).outline, greaterThan(0));
    expect(_shadow(t).outlineSoft, greaterThan(0));
    // The glass and the lines around it share iOS 27's capsule.
    expect(_shadow(t).eased, isTrue);
    expect(_theme(t).constants.regular.capsuleEase, 1);
    expect(_theme(t).constants.regularDark.capsuleEase, 1);
    expect(
      _ink(t, 'History'),
      GlassColors.tabBarSelectedIos27.color.toARGB32(),
    );
    expect(_ink(t, 'Settings'), GlassColors.tabBarLabelIos27.color.toARGB32());
    // The dark bar's outline shows at its round ends only.
    await _pump(t, brightness: Brightness.dark);
    expect(_shadow(t).outline, 0);
    expect(_shadow(t).outlineSoft, 0);
    expect(_shadow(t).outlineEnds, greaterThan(0));
    expect(_shadow(t).outlineSoftEnds, greaterThan(0));
  }, variant: _ios);

  /// The held lens's glass, light and dark.
  Future<(GlassVariantConstants, GlassVariantConstants)> lens(
    WidgetTester t, {
    double bend = 1,
    double overhang = 0,
  }) async {
    late GlassConstants found;
    await t.pumpWidget(
      Builder(
        builder: (context) => withTabLens(
          context,
          Builder(
            builder: (context) {
              found = LiquidGlassTheme.of(context).constants;
              return const SizedBox();
            },
          ),
          bend: bend,
          overhang: overhang,
        ),
      ),
    );
    return (found.clear, found.clearDark);
  }

  /// How far outward (pt) the glass of [c] looks from [depth] pt inside its
  /// outline.
  double shift(GlassVariantConstants c, double depth) =>
      c.lensStrength * math.max(0, c.lensBand - depth) -
      c.lensEdge * math.exp(-depth / c.lensEdgeDecay);

  testWidgets('iOS 27: the held lens is one smooth bend', (t) async {
    env(ios: 27);
    final (light, dark) = await lens(t, overhang: 5);
    for (final c in [light, dark]) {
      expect((c.lensVertical, c.lensEllipse), (0, 0));
      expect(c.capsuleEase, 1);
      // Measured on SwiftUI's TabView: the bend turns inward at the outline
      // and the page shows from about 4 pt further out over the bar's edge.
      expect(shift(c, 0), lessThan(-c.lensSpectrum));
      expect(shift(c, 1.9), closeTo(0, 1));
      expect(shift(c, 5.9), closeTo(4, 0.5));
      // The middle of a 73 pt lens is flat.
      expect(c.lensBand, closeTo(21, 1));
      // The bent page may show from that far.
      expect(c.backdropReach, greaterThanOrEqualTo(5));
      // Seven fixed colour bands, not a split growing with the bend.
      expect((c.dispersion, c.dispersionTangent), (0, 0));
      expect(c.lensSpectrum, closeTo(3, 0.1));
    }
    expect(dark.toneKnots, GlassVariantConstants.identityToneKnots);
    // The optics go with the bend as the lens settles.
    final flat = (await lens(t, bend: 0)).$1;
    expect((flat.lensEdge, flat.lensSpectrum, flat.rimIntensity), (0, 0, 0));
  }, variant: _ios);

  testWidgets('iOS 26 keeps its held lens', (t) async {
    env(ios: 26);
    final (light, dark) = await lens(t, overhang: 5);
    expect(light.lensVertical, tabLensLight.lensVertical);
    expect((light.backdropReach, light.lensSpectrum), (3, 0));
    expect(light.rimIntensity, tabLensLight.rimIntensity);
    expect(dark.toneKnots, tabLensDark.toneKnots);
  }, variant: _ios);

  testWidgets('iOS 27: the lens glass does not bend its own outline', (
    t,
  ) async {
    // Painted under the glass, the dark outline came back as a coloured ring
    // inside the round ends; iOS 26's soft shadow stays under it.
    for (final (ios, over) in [(27, true), (26, false)]) {
      env(ios: ios);
      await t.pumpWidget(held.bar());
      final g = await held.hold(t);
      final around = t.getRect(held.lens);
      final order = [
        for (final e in t.allElements)
          if (e.widget case LiquidGlass(glass: Glass.clear))
            'glass'
          else if (e.widget case CustomPaint(painter: BarShadow())
              when t.getRect(find.byWidget(e.widget)) == around)
            'outline',
      ];
      expect(order, over ? ['glass', 'outline'] : ['outline', 'glass']);
      await g.up();
      await t.pumpWidget(const SizedBox());
    }
  }, variant: _ios);

  test('only the iOS 27 lens has a dark outline', () {
    for (final dark in [false, true]) {
      final now = BarShadow.lens(dark: dark, ios27: true);
      final before = BarShadow.lens(dark: dark, ios27: false);
      expect(now.outline, greaterThan(0));
      expect((now.eased, now.outlineSoft), (true, 0));
      expect((before.outline, before.outlineEnds), (0, 0));
      expect(before.eased, isFalse);
      expect(before.opacity, dark ? 0 : TabBarMetrics.lensShadowOpacity);
    }
  });

  /// The bar's light and dark glass at [light] (0 at rest, 1 held).
  Future<GlassConstants> glass(WidgetTester t, double light) async {
    late GlassConstants found;
    await t.pumpWidget(
      Builder(
        builder: (context) => withTabBarGlass(
          context,
          Builder(
            builder: (context) {
              found = LiquidGlassTheme.of(context).constants;
              return const SizedBox();
            },
          ),
          light: light,
        ),
      ),
    );
    return found;
  }

  testWidgets('iOS 27: holding the bar lifts every tone alike', (t) async {
    env(ios: 27);
    final atRest = await glass(t, 0);
    final onHold = await glass(t, 1);
    for (final (rest, held, lift) in [
      (atRest.regular, onHold.regular, TabBarIos27.heldLift),
      (atRest.regularDark, onHold.regularDark, TabBarIos27.heldLiftDark),
    ]) {
      expect(held.fillColor, rest.fillColor);
      expect(held.fillOpacity, rest.fillOpacity);
      for (var i = 0; i < rest.toneKnots.length; i++) {
        expect(
          held.toneKnots[i],
          closeTo(math.min(1, rest.toneKnots[i] + lift), 1e-6),
        );
      }
    }
  }, variant: _ios);

  testWidgets('iOS 26: holding the light bar changes no tone', (t) async {
    env(ios: 26);
    final rest = await glass(t, 0);
    final held = await glass(t, 1);
    expect(held.regular.toneKnots, rest.regular.toneKnots);
  }, variant: _ios);

  testWidgets('iOS 26: holding the dark bar still clears its fill', (t) async {
    env(ios: 26);
    final held = (await glass(t, 1)).regularDark;
    expect(held.fillColor, GlassColors.tabBarPressedFill);
    expect(held.fillOpacity, 0.35);
    expect(held.toneKnots.first, 0.031);
  }, variant: _ios);

  for (final (ios, brightness, style, opacity) in const [
    (27, Brightness.dark, GlassFillStyle.darken, 0.09),
    (27, Brightness.light, GlassFillStyle.darken, 0.072),
    (26, Brightness.dark, GlassFillStyle.lighten, 0.133),
    (26, Brightness.light, GlassFillStyle.darken, 0.072),
  ]) {
    testWidgets('iOS $ios, ${brightness.name}: the pill on native glass', (
      t,
    ) async {
      env(ios: ios);
      await _pump(t, brightness: brightness, mode: GlassRenderMode.native);
      // The pill; the fills after it shade the lens.
      final pill = t.widget<GlassContentFill>(
        find.byType(GlassContentFill).first,
      );
      expect((pill.style, pill.opacity), (style, opacity));
    }, variant: _ios);
  }

  // The tint follows the glass from the pill's own level over a plain page,
  // which iOS 27's darker pill lowers.
  for (final (ios, brightness, reference) in const [
    (27, Brightness.dark, TabBarIos27.tintReferenceDark),
    (27, Brightness.light, TabBarMetrics.tintVibrancyReference),
    (26, Brightness.dark, TabBarMetrics.tintVibrancyReferenceDark),
    (26, Brightness.light, TabBarMetrics.tintVibrancyReference),
  ]) {
    testWidgets('iOS $ios, ${brightness.name}: the tint on native glass', (
      t,
    ) async {
      env(ios: ios);
      await _pump(t, brightness: brightness, mode: GlassRenderMode.native);
      final tinted = t
          .widgetList<GlassContentGlyphs>(find.byType(GlassContentGlyphs))
          .where((g) => !g.vibrant);
      expect(tinted, isNotEmpty);
      for (final g in tinted) {
        expect(g.reference, reference);
      }
    }, variant: _ios);
  }

  test('iOS 27: the tint moves by lightness, the pill darkens in dark too', () {
    env(ios: 27);
    // Kind 3: one lightness for every channel.
    expect(vibrancyTone(VibrancyKind.tint, dark: false).$4, 3);
    expect(vibrancyTone(VibrancyKind.tint, dark: true).$4, 3);
    // Kind 4: a grey page darkens, its colours stay.
    final (scale, lightness, lift, kind) = vibrancyTone(
      VibrancyKind.pill,
      dark: true,
    );
    expect(kind, 4);
    expect((scale + lightness) * 0.4 + lift, lessThan(0.4));
  });
}
