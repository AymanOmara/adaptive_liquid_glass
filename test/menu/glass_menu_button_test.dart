import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/menu/glass_menu_row.dart';
import 'package:adaptive_liquid_glass/src/menu/menu_metrics.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _app(
  List<String> picks, {
  Alignment at = Alignment.topRight,
  GlassMenuPlacement placement = GlassMenuPlacement.corner,
}) => MaterialApp(
  home: Scaffold(
    body: Align(
      alignment: at,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: GlassMenuButton(
          placement: placement,
          icon: CupertinoIcons.ellipsis,
          semanticLabel: 'More',
          items: [
            GlassMenuItem(label: 'Copy', onSelected: () => picks.add('copy')),
            GlassMenuItem(
              label: 'Delete',
              icon: CupertinoIcons.trash,
              destructive: true,
              onSelected: () => picks.add('delete'),
            ),
          ],
        ),
      ),
    ),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('opens over the button from its top end corner, and picks', (
    t,
  ) async {
    shaderEnv();
    final picks = <String>[];
    await t.pumpWidget(_app(picks));
    expect(find.text('Copy'), findsNothing);
    final button = t.getRect(find.bySemanticsLabel('More'));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final menu = t.getRect(
      find.ancestor(of: find.text('Copy'), matching: find.byType(LiquidGlass)),
    );
    // As SwiftUI's Menu: the menu covers its button.
    expect(menu.top, moreOrLessEquals(button.top, epsilon: 0.5));
    expect(menu.right, moreOrLessEquals(button.right, epsilon: 0.5));
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(picks, ['delete']);
    expect(find.text('Copy'), findsNothing);
  }, variant: ios);

  testWidgets('centred: centred on the button, top just above its centre', (
    t,
  ) async {
    shaderEnv();
    final picks = <String>[];
    await t.pumpWidget(
      _app(
        picks,
        at: Alignment.topCenter,
        placement: GlassMenuPlacement.centred,
      ),
    );
    final button = t.getRect(find.bySemanticsLabel('More'));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final menu = t.getRect(
      find.ancestor(of: find.text('Copy'), matching: find.byType(LiquidGlass)),
    );
    expect(menu.center.dx, moreOrLessEquals(button.center.dx, epsilon: 0.5));
    expect(
      menu.top,
      moreOrLessEquals(
        button.center.dy - MenuMetrics.pickerOffset,
        epsilon: .5,
      ),
    );
    await t.tap(find.text('Copy'));
    await t.pumpAndSettle();
    expect(picks, ['copy']);
  }, variant: ios);

  testWidgets('centred: near a side it stays inside the screen margin', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(_app([], placement: GlassMenuPlacement.centred));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final menu = t.getRect(
      find.ancestor(of: find.text('Copy'), matching: find.byType(LiquidGlass)),
    );
    final screen = t.view.physicalSize / t.view.devicePixelRatio;
    expect(
      menu.right,
      moreOrLessEquals(screen.width - MenuMetrics.screenMargin, epsilon: .5),
    );
  }, variant: ios);

  testWidgets('near the bottom it opens upwards from the bottom corner', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(_app([], at: Alignment.bottomLeft));
    final button = t.getRect(find.bySemanticsLabel('More'));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final menu = t.getRect(
      find.ancestor(of: find.text('Copy'), matching: find.byType(LiquidGlass)),
    );
    expect(menu.bottom, moreOrLessEquals(button.bottom, epsilon: 0.5));
    expect(menu.left, moreOrLessEquals(button.left, epsilon: 0.5));
  }, variant: ios);

  testWidgets('tapping outside closes it without choosing', (t) async {
    shaderEnv();
    final picks = <String>[];
    await t.pumpWidget(_app(picks));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(100, 500));
    await t.pumpAndSettle();
    expect(find.byType(GlassMenuRow), findsNothing);
    expect(picks, isEmpty);
  }, variant: ios);

  testWidgets('a destructive item is red', (t) async {
    shaderEnv();
    await t.pumpWidget(_app([]));
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final style = t.widget<Text>(find.text('Delete')).style!;
    expect(style.color!.toARGB32(), GlassSystemColors.red.color.toARGB32());
  }, variant: ios);

  testWidgets('Material: a Material 3 menu', (t) async {
    shaderEnv();
    final picks = <String>[];
    await t.pumpWidget(_app(picks));
    await t.tap(find.byType(IconButton));
    await t.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNWidgets(2));
    await t.tap(find.text('Copy'));
    await t.pumpAndSettle();
    expect(picks, ['copy']);
  }, variant: android);

  testWidgets('in a bar the menu does not merge with the buttons', (t) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: GlassNavigationBar(
            actions: [
              GlassMenuButton(
                icon: CupertinoIcons.ellipsis,
                semanticLabel: 'More',
                items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
              ),
            ],
          ),
        ),
      ),
    );
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    final menuGroup = find.ancestor(
      of: find.text('Copy'),
      matching: find.byType(GlassGroup),
    );
    // The menu's nearest glass group is its own, not the bar's (the
    // overlay is the button's descendant, so both are its ancestors).
    final barGroup = find.ancestor(
      of: find.byType(GlassMenuButton),
      matching: find.byType(GlassGroup),
    );
    expect(t.element(menuGroup.first), isNot(t.element(barGroup.first)));
  }, variant: ios);

  testWidgets('Material: a destructive item takes the error colour', (t) async {
    shaderEnv();
    await t.pumpWidget(_app([]));
    await t.tap(find.byType(IconButton));
    await t.pumpAndSettle();
    final error = Theme.of(t.element(find.text('Delete'))).colorScheme.error;
    expect(
      DefaultTextStyle.of(t.element(find.text('Delete'))).style.color,
      error,
    );
    expect(
      DefaultTextStyle.of(t.element(find.text('Copy'))).style.color,
      isNot(error),
    );
    expect(
      IconTheme.of(t.element(find.byIcon(CupertinoIcons.trash))).color,
      error,
    );
  }, variant: android);

  Widget tinted() => MaterialApp(
    home: Scaffold(
      body: Center(
        child: GlassMenuButton(
          icon: CupertinoIcons.ellipsis,
          semanticLabel: 'More',
          items: [
            GlassMenuItem(
              label: 'Pay',
              icon: CupertinoIcons.money_dollar,
              color: const Color(0xFF00AA55),
              onSelected: () {},
            ),
            GlassMenuItem(
              label: 'Delete',
              icon: CupertinoIcons.trash,
              color: const Color(0xFF00AA55),
              destructive: true,
              onSelected: () {},
            ),
          ],
        ),
      ),
    ),
  );

  testWidgets('a coloured item tints its label and icon; destructive wins', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(tinted());
    await t.tap(find.bySemanticsLabel('More'));
    await t.pumpAndSettle();
    expect(
      t.widget<Text>(find.text('Pay')).style!.color,
      const Color(0xFF00AA55),
    );
    expect(
      t.widget<Icon>(find.byIcon(CupertinoIcons.money_dollar)).color,
      const Color(0xFF00AA55),
    );
    expect(
      t.widget<Text>(find.text('Delete')).style!.color!.toARGB32(),
      GlassSystemColors.red.color.toARGB32(),
    );
  }, variant: ios);

  testWidgets('Material: a coloured item tints its label and icon', (t) async {
    shaderEnv();
    await t.pumpWidget(tinted());
    await t.tap(find.byType(IconButton));
    await t.pumpAndSettle();
    expect(
      DefaultTextStyle.of(t.element(find.text('Pay'))).style.color,
      const Color(0xFF00AA55),
    );
    expect(
      IconTheme.of(t.element(find.byIcon(CupertinoIcons.money_dollar))).color,
      const Color(0xFF00AA55),
    );
    final error = Theme.of(t.element(find.text('Delete'))).colorScheme.error;
    expect(
      DefaultTextStyle.of(t.element(find.text('Delete'))).style.color,
      error,
    );
  }, variant: android);

  testWidgets('a menu that was never opened disposes cleanly', (t) async {
    shaderEnv();
    await t.pumpWidget(_app([]));
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  }, variant: ios);
}
