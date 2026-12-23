import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/menu/glass_menu_panel.dart';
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

GlassContextMenu _menu([int rows = 1]) => GlassContextMenu(
  items: [
    for (var i = 0; i < rows; i++)
      GlassMenuItem(label: 'Row $i', onSelected: () {}),
  ],
  child: _item,
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void size(WidgetTester t, Size s) {
    t.view.physicalSize = s * t.view.devicePixelRatio;
    addTearDown(t.view.reset);
  }

  testWidgets('an open context menu follows its item through a resize', (
    t,
  ) async {
    shaderEnv();
    size(t, const Size(800, 600));
    await t.pumpWidget(appHost(_menu()));
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    size(t, const Size(400, 800));
    await t.pumpAndSettle();
    final panel = t.getRect(find.byType(GlassMenuPanel));
    final lifted = t.getRect(find.text('Photo').last);
    expect(panel.center.dx, moreOrLessEquals(200, epsilon: 1));
    expect(panel.top, greaterThan(400));
    expect(lifted.top, greaterThan(300));
    // It goes back to where the item is now.
    await t.tapAt(const Offset(10, 10));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(t.getCenter(find.text('Photo').last).dx, lessThan(250));
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('a long context menu stays inside the safe area', (t) async {
    shaderEnv();
    size(t, const Size(400, 700));
    final dpr = t.view.devicePixelRatio;
    t.view.padding = FakeViewPadding(top: 59 * dpr, bottom: 34 * dpr);
    await t.pumpWidget(appHost(_menu(30)));
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    final panel = t.getRect(find.byType(GlassMenuPanel));
    expect(panel.top, greaterThanOrEqualTo(59));
    expect(panel.bottom, lessThanOrEqualTo(700 - 34));
  }, variant: ios);

  testWidgets('the context menu offers a labelled dismiss target', (t) async {
    shaderEnv();
    final semantics = t.ensureSemantics();
    await t.pumpWidget(appHost(_menu()));
    await t.longPress(find.text('Photo'));
    await t.pumpAndSettle();
    final dismiss = find.semantics.byLabel('Dismiss');
    expect(dismiss, findsOne);
    t.semantics.tap(dismiss);
    await t.pumpAndSettle();
    expect(find.byType(GlassMenuPanel), findsNothing);
    semantics.dispose();
  }, variant: ios);
}
