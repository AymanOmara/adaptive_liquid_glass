import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/safe_area_bar/bottom_action_bar_metrics.dart';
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
}) => MaterialApp(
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
        child: Builder(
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
}
