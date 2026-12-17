import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/button/material_glass_button.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/safe_area_bar/bottom_action_bar_metrics.dart';
import 'package:adaptive_liquid_glass/src/scaffold/tab_bar_scroll_edge.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

EdgeInsets? _seen;

void _size(WidgetTester t) {
  t.view.physicalSize = const Size(400, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Widget _host({
  required List<Widget> actions,
  Widget? leading,
  TextDirection direction = TextDirection.ltr,
  Brightness brightness = Brightness.light,
  Widget? child,
}) => MaterialApp(
  theme: ThemeData(brightness: brightness),
  home: MediaQuery(
    data: const MediaQueryData(
      size: Size(400, 800),
      padding: EdgeInsets.only(top: 50, bottom: 30),
    ),
    child: Directionality(
      textDirection: direction,
      child: GlassBottomActionBar(
        leading: leading,
        actions: actions,
        child:
            child ??
            Builder(
              builder: (context) {
                _seen = MediaQuery.paddingOf(context);
                return const SizedBox.expand();
              },
            ),
      ),
    ),
  ),
);

Widget _button(String key, {GlassControlSize? size}) =>
    GlassButton(key: Key(key), size: size, onPressed: () {}, child: Text(key));

/// A list long enough to run under the bar.
Widget _list() => ListView(
  children: [
    for (var i = 0; i < 40; i++) SizedBox(height: 50, child: Text('row $i')),
  ],
);

/// The width the actions share: the screen less the side insets, the
/// leading content and the gaps.
double _shared({required int actions, double leading = 0}) {
  final gaps =
      (actions - 1) * BottomActionBarMetrics.gap +
      (leading > 0 ? leading + BottomActionBarMetrics.gap : 0);
  return (400 - 2 * BottomActionBarMetrics.edgeInset - gaps) / actions;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('one action spans the width inside the side insets', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(_host(actions: [_button('pay')]));
    await t.pump();
    final pay = t.getRect(find.byKey(const Key('pay')));
    expect(pay.left, BottomActionBarMetrics.edgeInset);
    expect(pay.right, 400 - BottomActionBarMetrics.edgeInset);
    final row = t.getRect(find.byKey(BottomActionBarMetrics.rowKey));
    expect(row.bottom, 800 - 30 - BottomActionBarMetrics.bottomInset);
  }, variant: ios);

  testWidgets('content is inset clear of the bar', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(_host(actions: [_button('pay')]));
    await t.pump();
    final row = t.getRect(find.byKey(BottomActionBarMetrics.rowKey));
    expect(
      _seen!.bottom,
      moreOrLessEquals(
        30 +
            row.height +
            BottomActionBarMetrics.topInset +
            BottomActionBarMetrics.bottomInset,
      ),
    );
    expect(_seen!.top, 50);
  }, variant: ios);

  testWidgets('two actions share the width equally', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(_host(actions: [_button('a'), _button('b')]));
    await t.pump();
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    expect(a.width, closeTo(b.width, 0.01));
    expect(b.left - a.right, BottomActionBarMetrics.gap);
  }, variant: ios);

  testWidgets('leading keeps its width and sits at the start', (t) async {
    shaderEnv();
    _size(t);
    const lead = SizedBox(key: Key('lead'), width: 80, height: 20);
    await t.pumpWidget(_host(leading: lead, actions: [_button('pay')]));
    await t.pump();
    expect(t.getRect(find.byKey(const Key('lead'))).left, 16);
    expect(t.getRect(find.byKey(const Key('pay'))).left, 16 + 80 + 12);

    await t.pumpWidget(
      _host(
        leading: lead,
        actions: [_button('pay')],
        direction: TextDirection.rtl,
      ),
    );
    await t.pump();
    expect(t.getRect(find.byKey(const Key('lead'))).right, 400 - 16);
    expect(t.getRect(find.byKey(const Key('pay'))).left, 16);
  }, variant: ios);

  testWidgets('buttons default to large; an explicit size wins', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      _host(
        actions: [
          _button('a'),
          _button('b', size: GlassControlSize.regular),
        ],
      ),
    );
    await t.pump();
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    expect(a.height, greaterThan(b.height));
  }, variant: ios);

  testWidgets('lays out on the Material path', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(_host(actions: [_button('a'), _button('b')]));
    await t.pump();
    expect(t.takeException(), isNull);
    final a = t.getRect(find.byKey(const Key('a')));
    expect(a.left, BottomActionBarMetrics.edgeInset);
  }, variant: android);

  testWidgets('three actions share the width equally', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      _host(actions: [_button('a'), _button('b'), _button('c')]),
    );
    await t.pump();
    final each = _shared(actions: 3);
    for (final k in ['a', 'b', 'c']) {
      expect(t.getRect(find.byKey(Key(k))).width, closeTo(each, 0.01));
    }
    expect(
      t.getRect(find.byKey(const Key('c'))).right,
      closeTo(400 - BottomActionBarMetrics.edgeInset, 0.01),
    );
  }, variant: ios);

  testWidgets('actions share what leading leaves', (t) async {
    shaderEnv();
    _size(t);
    const lead = SizedBox(key: Key('lead'), width: 80, height: 20);
    await t.pumpWidget(
      _host(leading: lead, actions: [_button('a'), _button('b')]),
    );
    await t.pump();
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    final each = _shared(actions: 2, leading: 80);
    expect(t.getRect(find.byKey(const Key('lead'))).width, 80);
    expect(a.width, closeTo(each, 0.01));
    expect(b.width, closeTo(each, 0.01));
    expect(a.left, BottomActionBarMetrics.edgeInset + 80 + 12);
    expect(b.left - a.right, BottomActionBarMetrics.gap);
    expect(b.right, 400 - BottomActionBarMetrics.edgeInset);
  }, variant: ios);

  testWidgets('right to left puts the first action on the right', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      _host(
        actions: [_button('a'), _button('b')],
        direction: TextDirection.rtl,
      ),
    );
    await t.pump();
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    expect(a.right, 400 - BottomActionBarMetrics.edgeInset);
    expect(b.left, BottomActionBarMetrics.edgeInset);
    expect(a.left - b.right, BottomActionBarMetrics.gap);
    expect(a.width, closeTo(b.width, 0.01));
  }, variant: ios);

  testWidgets('right to left with leading: leading, then the actions', (
    t,
  ) async {
    shaderEnv();
    _size(t);
    const lead = SizedBox(key: Key('lead'), width: 80, height: 20);
    await t.pumpWidget(
      _host(
        leading: lead,
        actions: [_button('a'), _button('b')],
        direction: TextDirection.rtl,
      ),
    );
    await t.pump();
    final l = t.getRect(find.byKey(const Key('lead')));
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    expect(l.right, 400 - BottomActionBarMetrics.edgeInset);
    expect(l.left - a.right, BottomActionBarMetrics.gap);
    expect(a.left - b.right, BottomActionBarMetrics.gap);
    expect(b.left, BottomActionBarMetrics.edgeInset);
  }, variant: ios);

  testWidgets('a size on the bar sets the buttons\' default', (t) async {
    shaderEnv();
    _size(t);
    Widget bar(GlassControlSize size) => MaterialApp(
      home: GlassBottomActionBar(
        size: size,
        actions: [_button('a')],
        child: const SizedBox.expand(),
      ),
    );
    await t.pumpWidget(bar(GlassControlSize.large));
    await t.pump();
    final large = t.getRect(find.byKey(const Key('a'))).height;
    await t.pumpWidget(bar(GlassControlSize.small));
    await t.pump();
    expect(t.getRect(find.byKey(const Key('a'))).height, lessThan(large));
  }, variant: ios);

  for (final brightness in Brightness.values) {
    testWidgets('scroll edge fades to the ${brightness.name} page', (t) async {
      shaderEnv();
      _size(t);
      await t.pumpWidget(
        _host(actions: [_button('a')], brightness: brightness, child: _list()),
      );
      await t.pump();
      await t.pump();
      expect(t.takeException(), isNull);
      final edge = t.widget<TabBarScrollEdge>(find.byType(TabBarScrollEdge));
      expect(
        edge.color,
        ThemeData(brightness: brightness).scaffoldBackgroundColor,
      );
    }, variant: ios);
  }

  testWidgets('dark mode lays out like light mode', (t) async {
    shaderEnv();
    _size(t);
    Future<Rect> rectIn(Brightness b) async {
      await t.pumpWidget(
        _host(
          leading: const SizedBox(key: Key('lead'), width: 80, height: 20),
          actions: [_button('a'), _button('b')],
          brightness: b,
        ),
      );
      await t.pump();
      return t.getRect(find.byKey(const Key('b')));
    }

    final light = await rectIn(Brightness.light);
    final dark = await rectIn(Brightness.dark);
    expect(t.takeException(), isNull);
    expect(dark, light);
  }, variant: ios);

  testWidgets('backgroundColor overrides the page colour', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: GlassBottomActionBar(
          backgroundColor: const Color(0xFF102030),
          actions: [_button('a')],
          child: _list(),
        ),
      ),
    );
    await t.pump();
    await t.pump();
    final edge = t.widget<TabBarScrollEdge>(find.byType(TabBarScrollEdge));
    expect(edge.color, const Color(0xFF102030));
  }, variant: ios);

  testWidgets('scrollEdgeEffect false draws no fade', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      MaterialApp(
        home: GlassBottomActionBar(
          scrollEdgeEffect: false,
          actions: [_button('a')],
          child: _list(),
        ),
      ),
    );
    await t.pump();
    await t.pump();
    expect(find.byType(TabBarScrollEdge), findsNothing);
  }, variant: ios);

  testWidgets('Material path: actions share the width, in RTL and dark', (
    t,
  ) async {
    shaderEnv();
    _size(t);
    const lead = SizedBox(key: Key('lead'), width: 80, height: 20);
    await t.pumpWidget(
      _host(
        leading: lead,
        actions: [_button('a'), _button('b')],
        direction: TextDirection.rtl,
        brightness: Brightness.dark,
      ),
    );
    await t.pump();
    expect(t.takeException(), isNull);
    final a = t.getRect(find.byKey(const Key('a')));
    final b = t.getRect(find.byKey(const Key('b')));
    final each = _shared(actions: 2, leading: 80);
    expect(a.width, closeTo(each, 0.01));
    expect(b.width, closeTo(each, 0.01));
    expect(t.getRect(find.byKey(const Key('lead'))).right, 400 - 16);
    expect(b.left, BottomActionBarMetrics.edgeInset);
  }, variant: android);

  testWidgets('Material path: buttons default to large', (t) async {
    shaderEnv();
    _size(t);
    await t.pumpWidget(
      _host(
        actions: [
          _button('a'),
          _button('b', size: GlassControlSize.small),
        ],
      ),
    );
    await t.pump();
    GlassControlSize sizeOf(String key) => t
        .widget<MaterialGlassButton>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(MaterialGlassButton),
          ),
        )
        .size;
    expect(sizeOf('a'), GlassControlSize.large);
    expect(sizeOf('b'), GlassControlSize.small);
  }, variant: android);
}
