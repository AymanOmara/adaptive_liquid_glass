import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

const _items = [
  GlassTabBarItem(icon: CupertinoIcons.house_fill, label: 'Home'),
  GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
];

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

Widget _scaffold(
  ScrollController controller, {
  required GlassTabBarMinimizeBehavior behavior,
  int selected = 0,
  ValueChanged<int>? onSelected,
}) => MaterialApp(
  home: GlassScaffold(
    tabBar: GlassTabBar(
      items: _items,
      selectedIndex: selected,
      onSelected: onSelected ?? (_) {},
      minimizeBehavior: behavior,
    ),
    body: ListView(
      controller: controller,
      children: [
        for (var i = 0; i < 60; i++) SizedBox(height: 44, child: Text('R$i')),
      ],
    ),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a cancelled pointer selects no tab', (t) async {
    final picked = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassTabBar(
              items: _items,
              selectedIndex: 0,
              onSelected: picked.add,
            ),
          ),
        ),
      ),
    );
    final g = await t.startGesture(t.getCenter(find.text('Settings')));
    await t.pump(const Duration(milliseconds: 100));
    await g.cancel();
    await t.pumpAndSettle();
    expect(picked, isEmpty);
    // The bar still takes the next tap.
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(picked, [1]);
  }, variant: _ios);

  testWidgets('a scroll that starts on a tab selects nothing', (t) async {
    final picked = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              Center(
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: picked.add,
                ),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    await t.drag(find.text('Settings'), const Offset(0, -200));
    await t.pumpAndSettle();
    expect(picked, isEmpty);
  }, variant: _ios);

  testWidgets('a tap still selects inside a scroll view', (t) async {
    final picked = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              Center(
                child: GlassTabBar(
                  items: _items,
                  selectedIndex: 0,
                  onSelected: picked.add,
                ),
              ),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    await t.tap(find.text('Settings'));
    await t.pumpAndSettle();
    expect(picked, [1]);
  }, variant: _ios);

  testWidgets('scrolling under a held bar does not leave it stuck', (t) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    final picked = <int>[];
    await t.pumpWidget(
      _scaffold(
        c,
        behavior: GlassTabBarMinimizeBehavior.onScrollDown,
        onSelected: picked.add,
      ),
    );
    await t.pumpAndSettle();
    final g = await t.startGesture(t.getCenter(find.text('Settings')));
    await t.pump(const Duration(milliseconds: 100));
    // The page is still coasting from a fling.
    c.jumpTo(100);
    await t.pump(const Duration(milliseconds: 100));
    c.jumpTo(300);
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(picked, [1], reason: 'the held press still selects');
  }, variant: _ios);

  testWidgets('leaving onScrollDown brings a minimized bar back', (t) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      _scaffold(c, behavior: GlassTabBarMinimizeBehavior.onScrollDown),
    );
    c.jumpTo(100);
    c.jumpTo(300);
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsNothing);
    await t.pumpWidget(
      _scaffold(c, behavior: GlassTabBarMinimizeBehavior.never),
    );
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  }, variant: _ios);
}
