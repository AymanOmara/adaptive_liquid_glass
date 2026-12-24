import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/menu/glass_menu_panel.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

GlassMenuButton _button([int rows = 3]) => GlassMenuButton(
  items: [
    for (var i = 0; i < rows; i++)
      GlassMenuItem(label: 'Row $i', onSelected: () {}),
  ],
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void size(WidgetTester t, Size s) {
    t.view.physicalSize = s * t.view.devicePixelRatio;
    addTearDown(t.view.reset);
  }

  testWidgets('an open menu stays on its button through a resize', (t) async {
    shaderEnv();
    size(t, const Size(800, 900));
    await t.pumpWidget(
      appHost(Align(alignment: Alignment.bottomCenter, child: _button())),
    );
    final opener = find.bySemanticsLabel('More');
    await t.tap(opener);
    await t.pumpAndSettle();
    size(t, const Size(800, 400));
    await t.pumpAndSettle();
    final panel = t.getRect(find.byType(GlassMenuPanel));
    expect(panel.bottom, greaterThan(370));
    expect(panel.bottom, lessThanOrEqualTo(400));
  }, variant: ios);

  testWidgets('in a short nested navigator the menu is not cut off', (t) async {
    shaderEnv();
    size(t, const Size(400, 800));
    await t.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            SizedBox(
              height: 500,
              child: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => Center(child: _button(8)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final panel = t.getRect(find.byType(GlassMenuPanel));
    expect(panel.top, greaterThanOrEqualTo(0));
    expect(panel.bottom, lessThanOrEqualTo(500));
  }, variant: ios);

  testWidgets('Escape closes the menu', (t) async {
    shaderEnv();
    await t.pumpWidget(appHost(_button()));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(GlassMenuPanel), findsNothing);
  }, variant: ios);

  testWidgets('Escape closes a menu opened from the keyboard', (t) async {
    shaderEnv();
    await t.pumpWidget(appHost(_button()));
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.byType(GlassMenuPanel), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(GlassMenuPanel), findsNothing);
  }, variant: ios);

  testWidgets('a menu opened while typing keeps the field focused', (t) async {
    shaderEnv();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await t.pumpWidget(
      appHost(
        Column(
          children: [
            TextField(focusNode: focus),
            _button(),
          ],
        ),
      ),
    );
    focus.requestFocus();
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
  }, variant: ios);
}
