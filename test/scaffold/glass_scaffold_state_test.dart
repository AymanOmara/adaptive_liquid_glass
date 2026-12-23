import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

const _items = [
  GlassTabBarItem(icon: CupertinoIcons.house_fill, label: 'Home'),
  GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
];

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);

class _Counter extends StatefulWidget {
  const _Counter();
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const Text('body');
}

Widget _app({
  bool tabBar = true,
  bool accessory = false,
  Widget body = const _Counter(),
  GlassTabBarMinimizeBehavior behavior = GlassTabBarMinimizeBehavior.automatic,
}) => MaterialApp(
  home: GlassScaffold(
    tabBar: tabBar
        ? GlassTabBar(
            items: _items,
            selectedIndex: 0,
            onSelected: (_) {},
            minimizeBehavior: behavior,
          )
        : null,
    bottomAccessory: accessory
        ? const GlassBottomAccessory(child: Text('Playing'))
        : null,
    body: body,
  ),
);

Widget _list(Key key, ScrollController c) => ListView(
  key: key,
  controller: c,
  children: [
    for (var i = 0; i < 80; i++) SizedBox(height: 44, child: Text('R$i')),
  ],
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('hiding the tab bar keeps the body state', (t) async {
    await t.pumpWidget(_app());
    final before = t.state(find.byType(_Counter));
    await t.pumpWidget(_app(tabBar: false));
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Counter)), same(before));
  }, variant: _ios);

  testWidgets('hiding the tab bar keeps the floating button state', (t) async {
    Widget app(bool tabBar) => MaterialApp(
      home: GlassScaffold(
        tabBar: tabBar
            ? GlassTabBar(items: _items, selectedIndex: 0, onSelected: (_) {})
            : null,
        floatingActionButton: const _Counter(),
        body: const SizedBox(),
      ),
    );
    await t.pumpWidget(app(true));
    final before = t.state(find.byType(_Counter));
    await t.pumpWidget(app(false));
    expect(t.state(find.byType(_Counter)), same(before));
    await t.pumpWidget(app(true));
    expect(t.state(find.byType(_Counter)), same(before));
  }, variant: _ios);

  testWidgets('showing an accessory keeps the tab bar state', (t) async {
    await t.pumpWidget(_app());
    final before = t.state(find.byType(GlassTabBar));
    await t.pumpWidget(_app(accessory: true));
    await t.pumpAndSettle();
    expect(t.state(find.byType(GlassTabBar)), same(before));
  }, variant: _ios);

  testWidgets('scrolling up on another page does not minimize the bar', (
    t,
  ) async {
    final a = ScrollController();
    final b = ScrollController(initialScrollOffset: 1000);
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    Widget page(int i) => _app(
      behavior: GlassTabBarMinimizeBehavior.onScrollDown,
      body: IndexedStack(
        index: i,
        children: [_list(const Key('a'), a), _list(const Key('b'), b)],
      ),
    );
    await t.pumpWidget(page(0));
    a.jumpTo(30);
    await t.pumpWidget(page(1));
    b.jumpTo(980);
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  }, variant: _ios);
}
