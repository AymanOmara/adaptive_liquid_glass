import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/scaffold/tab_bar_scroll_edge.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Colors, MaterialApp;

final _ios = TargetPlatformVariant.only(TargetPlatform.iOS);
const _green = Color(0xFF2E7D32);

Widget _rows() => ListView(
  children: [
    for (var i = 0; i < 60; i++) SizedBox(height: 44, child: Text('Row $i')),
  ],
);

Widget _app(Widget body) => MaterialApp(
  home: GlassScaffold(
    backgroundColor: Colors.white,
    tabBar: GlassTabBar(
      items: const [
        GlassTabBarItem(icon: CupertinoIcons.house_fill, label: 'Home'),
        GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
      ],
      selectedIndex: 0,
      onSelected: (_) {},
    ),
    body: body,
  ),
);

Color _edgeColor(WidgetTester t) =>
    t.widget<TabBarScrollEdge>(find.byType(TabBarScrollEdge)).color;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('the tab bar edge fades to the scaffold colour by default', (
    t,
  ) async {
    await t.pumpWidget(_app(_rows()));
    await t.pump();
    await t.pump();
    expect(_edgeColor(t), Colors.white);
  }, variant: _ios);

  testWidgets('a GlassPageColor page sets the tab bar edge colour', (t) async {
    await t.pumpWidget(_app(GlassPageColor(color: _green, child: _rows())));
    await t.pump();
    await t.pump();
    expect(_edgeColor(t), _green);
  }, variant: _ios);

  testWidgets('a page kept offstage with tickers off does not count', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        Stack(
          children: [
            _rows(),
            const TickerMode(
              enabled: false,
              child: GlassPageColor(color: _green, child: SizedBox()),
            ),
          ],
        ),
      ),
    );
    await t.pump();
    await t.pump();
    expect(_edgeColor(t), Colors.white);
  }, variant: _ios);

  testWidgets('a GlassForm reports its background', (t) async {
    await t.pumpWidget(
      _app(
        GlassForm(
          backgroundColor: _green,
          children: [
            for (var i = 0; i < 20; i++)
              GlassListSection(
                children: [GlassListTile(title: Text('Row $i'))],
              ),
          ],
        ),
      ),
    );
    await t.pump();
    await t.pump();
    expect(_edgeColor(t), _green);
  }, variant: _ios);

  testWidgets('removing the page restores the scaffold colour', (t) async {
    await t.pumpWidget(_app(GlassPageColor(color: _green, child: _rows())));
    await t.pump();
    await t.pump();
    await t.pumpWidget(_app(_rows()));
    await t.pump();
    await t.pump();
    expect(_edgeColor(t), Colors.white);
  }, variant: _ios);
}
