import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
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
}
