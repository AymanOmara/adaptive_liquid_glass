import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(List<Widget> rows) => MaterialApp(
  home: Scaffold(
    body: ListView(children: [GlassListSection(children: rows)]),
  ),
);

/// The section's hairlines: 1-pt coloured boxes.
Finder _hairlines = find.byWidgetPredicate(
  (w) => w is PositionedDirectional && w.height == 1,
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a row added after an open group keeps its children\'s state', (
    t,
  ) async {
    const group = GlassDisclosureGroup(
      key: ValueKey('group'),
      label: Text('Advanced'),
      initiallyExpanded: true,
      children: [GlassListTile(title: TextField())],
    );
    await t.pumpWidget(_app(const [group]));
    await t.enterText(find.byType(TextField), 'kept');
    await t.pumpWidget(_app(const [group, GlassListTile(title: Text('More'))]));
    expect(find.text('kept'), findsOneWidget);
    await t.pumpWidget(_app(const [group]));
    expect(find.text('kept'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a nested group does not double the hairline below it', (
    t,
  ) async {
    await t.pumpWidget(
      _app(const [
        GlassDisclosureGroup(
          label: Text('Outer'),
          initiallyExpanded: true,
          children: [
            GlassDisclosureGroup(label: Text('Inner'), children: []),
            GlassListTile(title: Text('Last')),
          ],
        ),
        GlassListTile(title: Text('After')),
      ]),
    );
    // Under the outer label, the inner group and the last child: one each.
    final bottoms = [
      for (final element in _hairlines.evaluate())
        t.getRect(find.byWidget(element.widget)).bottom,
    ];
    expect(bottoms, hasLength(3));
    expect(bottoms.toSet(), hasLength(3));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
