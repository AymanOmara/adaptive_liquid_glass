import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  for (final (name, row) in <(String, Widget Function(bool))>[
    (
      'disclosure group',
      (e) => GlassDisclosureGroup(
        label: const Text('Row'),
        enabled: e,
        children: const [Text('child')],
      ),
    ),
    (
      'list tile',
      (e) => GlassListTile(title: const Text('Row'), enabled: e, onTap: () {}),
    ),
    (
      'sidebar row',
      (e) => SizedBox(
        height: 300,
        child: GlassSidebarList<int>(
          layout: GlassSidebarLayout.regular,
          onSelectionChanged: (_) {},
          sections: [
            GlassSidebarSection(
              items: [
                GlassSidebarItem(
                  value: 1,
                  title: const Text('Row'),
                  enabled: e,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ]) {
    testWidgets('a $name disabled mid-press drops its highlight', (t) async {
      Widget app(bool enabled) => MaterialApp(
        home: Scaffold(body: Column(children: [row(enabled)])),
      );
      await t.pumpWidget(app(true));
      final clear = _fills(t);
      final g = await t.startGesture(t.getCenter(find.text('Row')));
      await t.pump(const Duration(milliseconds: 200));
      expect(_fills(t), isNot(clear), reason: 'pressed');
      await t.pumpWidget(app(false));
      expect(t.takeException(), isNull);
      await g.up();
      await t.pumpAndSettle();
      await t.pumpWidget(app(true));
      expect(_fills(t), clear);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }
}

/// Every fill's colour, the pressed highlight among them.
String _fills(WidgetTester t) => [
  for (final b in t.widgetList<ColoredBox>(find.byType(ColoredBox)))
    '${b.color}',
  for (final b in t.widgetList<DecoratedBox>(find.byType(DecoratedBox)))
    '${b.decoration}',
].join();
