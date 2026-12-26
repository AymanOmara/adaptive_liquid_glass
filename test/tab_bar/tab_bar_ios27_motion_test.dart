import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/bar_shadow.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_bar_ios27.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';
import 'shader_lens_test.dart' show env, lens;

const _ios = TargetPlatformVariant({TargetPlatform.iOS});

Widget _bar({int selected = 0, ValueChanged<int>? onSelected}) => plainHost(
  GlassTabBar(
    mode: GlassRenderMode.shader,
    items: const [
      GlassTabBarItem(icon: CupertinoIcons.clock, label: 'History'),
      GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
    ],
    selectedIndex: selected,
    onSelected: onSelected ?? (_) {},
  ),
);

/// The lens on each frame after a finger lands on the other tab.
Future<List<Rect>> _travel(WidgetTester t) async {
  await t.pumpWidget(_bar());
  final g = await t.startGesture(t.getCenter(find.text('Settings')));
  final frames = <Rect>[];
  for (var i = 0; i < 90; i++) {
    await t.pump(const Duration(milliseconds: 16));
    if (lens.evaluate().isNotEmpty) frames.add(t.getRect(lens));
  }
  await g.up();
  await t.pumpAndSettle();
  return frames;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('iOS 27: the lens stretches off, overshoots and settles', (
    t,
  ) async {
    env(ios: 27);
    final frames = await _travel(t);
    final rest = frames.last;
    final widest = frames.reduce((a, b) => a.width > b.width ? a : b);
    expect(widest.width, greaterThan(rest.width + 4));
    expect(widest.center.dx, lessThan(rest.center.dx));
    // Longer means flatter.
    expect(widest.height, lessThan(rest.height));
    final furthest = frames
        .map((r) => r.center.dx)
        .reduce((a, b) => a > b ? a : b);
    expect(furthest - rest.center.dx, inInclusiveRange(1, 6));
  }, variant: _ios);

  // Apple's own three-tab bar, dragged steadily across in 57 frames.
  testWidgets("iOS 27: a dragged lens keeps Apple's height", (t) async {
    env(ios: 27);
    await t.pumpWidget(
      plainHost(
        SizedBox(
          width: 288,
          child: GlassTabBar(
            mode: GlassRenderMode.shader,
            items: [
              for (var i = 0; i < 3; i++)
                GlassTabBarItem(icon: CupertinoIcons.clock, label: 'T$i'),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    final from = t.getCenter(find.text('T0'));
    final g = await t.startGesture(from);
    final size = <int, Size>{};
    for (var i = 0; i < 60; i++) {
      if (i > 1) await g.moveTo(from + Offset(172 * (i - 1) / 58, 0));
      await t.pump(const Duration(microseconds: 16667));
      if (lens.evaluate().isNotEmpty) size[i] = t.getSize(lens);
    }
    await g.up();
    await t.pumpAndSettle();
    for (final (frame, width, height) in [
      (15, 119.5, 69.7),
      (21, 119.9, 69.0),
      (27, 118.9, 69.7),
      (33, 117.8, 71.0),
      (45, 116.8, 72.3),
      (57, 116.8, 72.3),
    ]) {
      expect(size[frame]!.width, closeTo(width, 2.5), reason: 'at $frame');
      expect(size[frame]!.height, closeTo(height, 1.5), reason: 'at $frame');
    }
  }, variant: _ios);

  // The pill on each frame after a quick tap on the other tab.
  Future<List<Rect>> tapped(WidgetTester t) async {
    var selected = 0;
    await t.pumpWidget(
      StatefulBuilder(
        builder: (_, setState) => _bar(
          selected: selected,
          onSelected: (i) => setState(() => selected = i),
        ),
      ),
    );
    await t.tap(find.text('Settings'));
    final pill = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is ShapeDecoration &&
          (w.decoration as ShapeDecoration).shape is StadiumBorder,
    );
    final frames = <Rect>[];
    for (var i = 0; i < 120; i++) {
      await t.pump(const Duration(milliseconds: 16));
      if (lens.evaluate().isEmpty) frames.add(t.getRect(pill));
    }
    await t.pumpAndSettle();
    return frames;
  }

  testWidgets('iOS 27: a tapped pill settles narrower, never shorter', (
    t,
  ) async {
    env(ios: 27);
    final frames = await tapped(t);
    final rest = frames.last;
    final narrowest = frames.reduce((a, b) => a.width < b.width ? a : b);
    expect(narrowest.width, lessThan(rest.width - 3));
    expect(narrowest.height, greaterThan(rest.height));
  }, variant: _ios);

  testWidgets('iOS 26: a tapped pill settles smaller, as before', (t) async {
    env(ios: 26);
    final frames = await tapped(t);
    final narrowest = frames.reduce((a, b) => a.width < b.width ? a : b);
    expect(narrowest.height, lessThanOrEqualTo(frames.last.height));
  }, variant: _ios);

  testWidgets('iOS 26: the lens narrows on its way, as before', (t) async {
    env(ios: 26);
    final frames = await _travel(t);
    final widest = frames.map((r) => r.width).reduce((a, b) => a > b ? a : b);
    expect(widest, lessThan(frames.last.width + 4));
  }, variant: _ios);

  testWidgets('iOS 27: reduced motion keeps the lens its size', (t) async {
    env(ios: 27);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final frames = await _travel(t);
    for (final r in frames.skip(40)) {
      expect(r.width, closeTo(frames.last.width, 0.5));
    }
    final widest = frames.map((r) => r.width).reduce((a, b) => a > b ? a : b);
    expect(widest, lessThan(frames.last.width + 4));
  }, variant: _ios);

  final pill = find.byWidgetPredicate(
    (w) =>
        w is DecoratedBox &&
        w.decoration is ShapeDecoration &&
        (w.decoration as ShapeDecoration).shape is StadiumBorder,
  );
  double pillOpacity(WidgetTester t) => t
      .widget<Opacity>(
        find.ancestor(of: pill, matching: find.byType(Opacity)).first,
      )
      .opacity;

  // Presses the selected tab and calls [each] with the time in ms.
  Future<void> press(WidgetTester t, void Function(int ms) each) async {
    await t.pumpWidget(_bar());
    final g = await t.startGesture(t.getCenter(find.text('History')));
    await t.pump();
    each(0);
    for (var ms = 16; ms <= 640; ms += 16) {
      await t.pump(const Duration(milliseconds: 16));
      each(ms);
    }
    await g.up();
    await t.pumpAndSettle();
  }

  testWidgets('iOS 27: a touch does not flash a lens at the pill', (t) async {
    env(ios: 27);
    final shown = <int, bool>{};
    await press(t, (ms) => shown[ms] = lens.evaluate().isNotEmpty);
    expect(shown[0], isFalse);
    expect(shown[48], isTrue);
    expect(shown[640], isTrue);
  }, variant: _ios);

  testWidgets('iOS 27: a quick tap keeps the tint on the pill until the lens '
      'shows', (t) async {
    env(ios: 27);
    var selected = 0;
    await t.pumpWidget(
      StatefulBuilder(
        builder: (_, setState) => _bar(
          selected: selected,
          onSelected: (i) => setState(() => selected = i),
        ),
      ),
    );
    Color? tint(String label) => t
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.text(label).first,
            matching: find.byType(RichText),
          ),
        )
        .text
        .style!
        .color;
    final chosen = tint('History');
    final plain = tint('Settings');
    expect(chosen, isNot(plain));
    await t.tap(find.text('Settings'));
    var before = 0;
    for (; before < 20; before++) {
      await t.pump(Duration(milliseconds: before == 0 ? 0 : 16));
      if (lens.evaluate().isNotEmpty) break;
      expect(tint('History'), chosen, reason: 'frame $before');
      expect(tint('Settings'), plain, reason: 'frame $before');
    }
    expect(before, inInclusiveRange(1, 19));
    await t.pumpAndSettle();
    expect(tint('History'), plain);
    expect(tint('Settings'), chosen);
  }, variant: _ios);

  // A tab's selected icon and its tint are one look: on iOS 27 they change
  // together, on the pill and in the lens.
  testWidgets('iOS 27: the selected icon comes and goes with the tint', (
    t,
  ) async {
    env(ios: 27);
    var selected = 0;
    await t.pumpWidget(
      plainHost(
        StatefulBuilder(
          builder: (_, setState) => GlassTabBar(
            mode: GlassRenderMode.shader,
            items: const [
              GlassTabBarItem(
                icon: CupertinoIcons.house,
                activeIcon: CupertinoIcons.house_fill,
                label: 'Home',
              ),
              GlassTabBarItem(
                icon: CupertinoIcons.person,
                activeIcon: CupertinoIcons.person_fill,
                label: 'Me',
              ),
            ],
            selectedIndex: selected,
            onSelected: (i) => setState(() => selected = i),
          ),
        ),
      ),
    );
    final filled = {CupertinoIcons.house_fill, CupertinoIcons.person_fill};
    Color? color(Element icon) => IconTheme.of(icon).color;
    final chosen = color(t.element(find.byIcon(CupertinoIcons.house_fill)));
    expect(color(t.element(find.byIcon(CupertinoIcons.person))), isNot(chosen));
    void together(String when) {
      for (final icon in t.elementList(find.byType(Icon))) {
        final glyph = (icon.widget as Icon).icon;
        expect(
          filled.contains(glyph),
          color(icon) == chosen,
          reason: '$glyph $when',
        );
      }
    }

    together('at rest');
    await t.tap(find.text('Me'));
    for (var i = 0; i < 40; i++) {
      await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
      together('on frame $i of a tap');
    }
    await t.pumpAndSettle();
    together('after a tap');
    expect(find.byIcon(CupertinoIcons.person_fill), findsOneWidget);

    final g = await t.startGesture(t.getCenter(find.text('Me')));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(-6, 0));
      await t.pump(const Duration(milliseconds: 16));
      together('on frame $i of a drag');
    }
    await g.up();
    await t.pumpAndSettle();
    together('after a drag');
  }, variant: _ios);

  // A page slow to draw holds the bar's frames back while its timers run.
  for (final (name, liftAfter, slow) in [
    ('outlasts a quick tap', 0, 200),
    ('spans the finger lifting', 16, 120),
  ]) {
    testWidgets('iOS 27: a slow frame that $name leaves no gap between the '
        'pill and the lens', (t) async {
      env(ios: 27);
      var selected = 0;
      await t.pumpWidget(
        StatefulBuilder(
          builder: (_, setState) => _bar(
            selected: selected,
            onSelected: (i) => setState(() => selected = i),
          ),
        ),
      );
      final g = await t.startGesture(t.getCenter(find.text('Settings')));
      if (liftAfter == 0) await g.up();
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      if (liftAfter > 0) await g.up();
      final widths = <double>[];
      for (var i = 0; i < 12; i++) {
        await t.pump(Duration(milliseconds: i == 0 ? slow : 16));
        final shown = lens.evaluate().isNotEmpty;
        if (shown) widths.add(t.getRect(lens).width);
        if (widths.isEmpty) {
          expect(pillOpacity(t), greaterThan(.5), reason: 'frame $i');
        }
      }
      // It rises as a smooth tap's does, not just a flicker of a lens.
      expect(widths.length, greaterThan(4));
      await t.pumpAndSettle();
      expect(pillOpacity(t), closeTo(1, .001));
    }, variant: _ios);
  }

  testWidgets('iOS 27: the lens bends and gets its outline as it lifts', (
    t,
  ) async {
    env(ios: 27);
    final bend = <double>[];
    final line = <double>[];
    await press(t, (_) {
      if (lens.evaluate().isEmpty) return;
      final c = LiquidGlassTheme.of(t.element(lens)).constants.clear;
      bend.add(c.lensStrength);
      final shadow = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<BarShadow>()
          .firstWhere(
            (s) =>
                s.outlineSoft == 0 &&
                s.outlineEnds <= TabBarIos27.lensOutlineEnds,
          );
      line.add(shadow.outline);
    });
    expect(bend.first, lessThan(bend.last * .7));
    expect(line.first, lessThan(line.last * .7));
  }, variant: _ios);

  testWidgets('iOS 27: the pill leaves the lens slowly', (t) async {
    env(ios: 27);
    final opacity = <int, double>{};
    await press(t, (ms) => opacity[ms] = pillOpacity(t));
    expect(opacity[0], 1);
    expect(opacity[64], closeTo(.5, .15));
    expect(opacity[144], lessThan(.05));
  }, variant: _ios);

  testWidgets('iOS 27: a lens held at the first tab sits as far out as '
      "Apple's", (t) async {
    final out = <int, double>{};
    for (final ios in [26, 27]) {
      env(ios: ios);
      await t.pumpWidget(_bar());
      final tab = t.getCenter(find.text('History')).dx;
      final bar = t.getCenter(find.byType(GlassTabBar)).dx;
      final g = await t.startGesture(t.getCenter(find.text('History')));
      for (var i = 0; i < 60; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      out[ios] = (t.getCenter(lens).dx - bar) / (tab - bar);
      await g.up();
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
    }
    expect(out[26], closeTo(1.06, .004));
    expect(out[27], closeTo(1.037, .004));
  }, variant: _ios);
}
