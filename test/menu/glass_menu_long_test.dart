import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/menu/glass_menu_panel.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _screen = Size(390, 844);
const _safe = EdgeInsets.only(top: 59, bottom: 34);

Future<List<String>> _open(
  WidgetTester t, {
  required Alignment at,
  int rows = 40,
  int children = 0,
}) async {
  shaderEnv();
  t.view.physicalSize = _screen;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final picks = <String>[];
  final c = GlassMenuController();
  await t.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(padding: _safe),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: at,
          child: Padding(
            padding: _safe + const EdgeInsets.all(16),
            child: GlassMenuButton(
              controller: c,
              icon: CupertinoIcons.ellipsis,
              semanticLabel: 'More',
              items: [
                for (var i = 0; i < rows; i++)
                  if (i == rows - 1 && children > 0)
                    GlassMenuItem.submenu(
                      label: 'Row $i',
                      items: [
                        for (var j = 0; j < children; j++)
                          GlassMenuItem(
                            label: 'Child $j',
                            onSelected: () => picks.add('child $j'),
                          ),
                      ],
                    )
                  else
                    GlassMenuItem(
                      label: 'Row $i',
                      onSelected: () => picks.add('row $i'),
                    ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  c.open();
  await t.pumpAndSettle();
  return picks;
}

Rect _panel(WidgetTester t) => t.getRect(find.byType(GlassMenuPanel));

void _expectOnScreen(Rect r) {
  expect(r.top, greaterThanOrEqualTo(_safe.top));
  expect(r.bottom, lessThanOrEqualTo(_screen.height - _safe.bottom));
}

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final (name, at) in [
    ('top', Alignment.topRight),
    ('middle', Alignment.centerRight),
    ('bottom', Alignment.bottomRight),
  ]) {
    testWidgets('a long menu opened at the $name stays on screen and scrolls '
        'to its last row', (t) async {
      final picks = await _open(t, at: at);
      expect(t.takeException(), isNull);
      _expectOnScreen(_panel(t));
      expect(find.text('Row 39').hitTestable(), findsNothing);
      await t.fling(find.byType(GlassMenuPanel), const Offset(0, -500), 6000);
      await t.pumpAndSettle();
      await t.tap(find.text('Row 39').hitTestable());
      await t.pumpAndSettle();
      expect(picks, ['row 39']);
    }, variant: ios);
  }

  testWidgets('a menu that would cross the bottom moves up, unscrolled', (
    t,
  ) async {
    await _open(t, at: Alignment.centerRight, rows: 12);
    _expectOnScreen(_panel(t));
    expect(find.text('Row 0').hitTestable(), findsOneWidget);
    expect(find.text('Row 11').hitTestable(), findsOneWidget);
  }, variant: ios);

  testWidgets('a menu that fits still opens from its button', (t) async {
    await _open(t, at: Alignment.topRight, rows: 3);
    expect(_panel(t).topRight, Offset(390 - 16, _safe.top + 16));
  }, variant: ios);

  testWidgets('a long submenu opened from the last row scrolls too, and the '
      'menu stays scrolled behind it', (t) async {
    final picks = await _open(t, at: Alignment.topRight, children: 30);
    await t.fling(find.byType(GlassMenuPanel), const Offset(0, -500), 6000);
    await t.pumpAndSettle();
    final before = t.getCenter(find.text('Row 38'));
    await t.tap(find.text('Row 39').hitTestable());
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    _expectOnScreen(_panel(t));
    // Receded to 0.96 but still scrolled to its end.
    expect((t.getCenter(find.text('Row 38')) - before).distance, lessThan(40));
    await t.fling(find.text('Child 3'), const Offset(0, -500), 6000);
    await t.pumpAndSettle();
    await t.tap(find.text('Child 29').hitTestable());
    await t.pumpAndSettle();
    expect(picks, ['child 29']);
  }, variant: ios);
}
