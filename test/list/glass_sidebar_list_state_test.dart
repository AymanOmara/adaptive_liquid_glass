import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

GlassSidebarSection<String> _section(String name, {int rows = 2}) =>
    GlassSidebarSection(
      header: Text(name),
      items: [
        for (var i = 0; i < rows; i++)
          GlassSidebarItem(value: '$name$i', title: Text('$name row $i')),
      ],
    );

Widget _app(
  List<GlassSidebarSection<String>> sections, {
  GlassSidebarLayout layout = GlassSidebarLayout.compact,
  ValueChanged<String>? onSelect,
  GlassRenderMode? mode,
  double textScale = 1,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(
    body: GlassSidebarList<String>(
      sections: sections,
      layout: layout,
      mode: mode,
      onSelectionChanged: onSelect ?? (_) {},
    ),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a collapsed section stays collapsed as sections are inserted '
      'and reordered', (t) async {
    shaderEnv();
    final a = _section('A'), b = _section('B');
    await t.pumpWidget(_app([a, b]));
    await t.tap(find.text('B'));
    await t.pumpAndSettle();
    expect(find.text('B row 0'), findsNothing);

    await t.pumpWidget(_app([_section('New'), _section('A'), _section('B')]));
    await t.pumpAndSettle();
    expect(find.text('B row 0'), findsNothing);
    expect(find.text('A row 0'), findsOneWidget);
    expect(find.text('New row 0'), findsOneWidget);

    await t.pumpWidget(_app([_section('B'), _section('A')]));
    await t.pumpAndSettle();
    expect(find.text('B row 0'), findsNothing);
    expect(find.text('A row 0'), findsOneWidget);
  }, variant: ios);

  testWidgets('a collapsed section stays collapsed once scrolled away', (
    t,
  ) async {
    shaderEnv();
    final sections = [
      _section('A'),
      for (var i = 0; i < 8; i++) _section('S$i', rows: 6),
    ];
    await t.pumpWidget(_app(sections));
    await t.tap(find.text('A'));
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView), const Offset(0, -2500));
    await t.pumpAndSettle();
    expect(find.text('A'), findsNothing);
    await t.drag(find.byType(ListView), const Offset(0, 4000));
    await t.pumpAndSettle();
    expect(find.text('A row 0'), findsNothing);
  }, variant: ios);

  for (final (name, layout, mode) in [
    ('compact', GlassSidebarLayout.compact, null),
    ('regular', GlassSidebarLayout.regular, null),
    ('Material', GlassSidebarLayout.compact, GlassRenderMode.material),
  ]) {
    testWidgets('$name: a row with a semanticLabel can still be activated', (
      t,
    ) async {
      shaderEnv();
      final handle = t.ensureSemantics();
      String? picked;
      await t.pumpWidget(
        _app(
          const [
            GlassSidebarSection(
              items: [
                GlassSidebarItem(
                  value: 'inbox',
                  title: Text('Inbox'),
                  semanticLabel: 'Inbox, 3 unread',
                ),
              ],
            ),
          ],
          layout: layout,
          mode: mode,
          onSelect: (v) => picked = v,
        ),
      );
      final node = find.semantics.byLabel('Inbox, 3 unread');
      expect(node, findsOne);
      t.semantics.tap(node);
      expect(picked, 'inbox');
      handle.dispose();
    }, variant: ios);
  }

  testWidgets('regular rows grow with large text', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _app([_section('A')], layout: GlassSidebarLayout.regular, textScale: 3),
    );
    expect(t.takeException(), isNull);
    expect(
      t.getRect(find.text('A row 1')).top,
      greaterThanOrEqualTo(t.getRect(find.text('A row 0')).bottom),
    );
    // Each row has room for its 3x line.
    expect(
      t.getRect(find.text('A row 1')).center.dy -
          t.getRect(find.text('A row 0')).center.dy,
      greaterThanOrEqualTo(17 * 3),
    );
  }, variant: ios);
}
