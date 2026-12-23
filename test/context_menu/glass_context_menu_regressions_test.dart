import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _item = SizedBox(
  width: 100,
  height: 60,
  child: ColoredBox(color: Colors.teal, child: Text('Photo')),
);

/// A nested navigator that starts 300 in and 100 down, as a detail pane's.
Widget _nested(Widget child) => MaterialApp(
  home: Scaffold(
    body: Padding(
      padding: const EdgeInsets.only(left: 300, top: 100),
      child: Navigator(
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => Align(alignment: Alignment.topCenter, child: child),
        ),
      ),
    ),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('with no items a long press does nothing', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(const GlassContextMenu(items: [], child: _item)),
    );
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Photo'), findsOneWidget);
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('in a nested navigator the item lifts where it is', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _nested(
        GlassContextMenu(
          items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
          child: _item,
        ),
      ),
    );
    final at = t.getRect(find.text('Photo'));
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    final lifted = t.getRect(find.text('Photo').last);
    expect(lifted.center.dx, moreOrLessEquals(at.center.dx, epsilon: 1));
  }, variant: ios);

  testWidgets('in a nested navigator the Material menu opens at the finger', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      _nested(
        GlassContextMenu(
          items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
          child: _item,
        ),
      ),
    );
    final at = t.getCenter(find.text('Photo'));
    await t.longPressAt(at);
    await t.pumpAndSettle();
    final menu = t.getRect(find.byType(PopupMenuItem<GlassMenuItem>));
    expect((menu.left - at.dx).abs(), lessThan(20));
  }, variant: android);

  testWidgets('in a nested navigator the lifted item stays inside it', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        home: Padding(
          padding: const EdgeInsets.only(right: 400, bottom: 200),
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => Align(
                alignment: Alignment.bottomRight,
                child: GlassContextMenu(
                  items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
                  child: _item,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    // The navigator is 400 x 400.
    final photo = t.getRect(find.text('Photo').last);
    final menu = t.getRect(find.text('Copy'));
    expect(photo.left, lessThan(400));
    expect(photo.right, lessThanOrEqualTo(400));
    expect(menu.bottom, lessThanOrEqualTo(400));
  }, variant: ios);
}
