import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

class _Row extends StatefulWidget {
  const _Row(this.name, {super.key});
  final String name;
  @override
  State<_Row> createState() => _RowState();
}

class _RowState extends State<_Row> {
  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 44, child: Text(widget.name));
}

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

Widget _keyed(String n) => _Row(n, key: ValueKey(n));

State _state(WidgetTester t, String n) => t.state(find.byKey(ValueKey(n)));

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    for (final (name, list) in <(String, Widget Function(List<String>))>[
      (
        'section',
        (rows) => ListView(
          children: [
            GlassListSection(children: [for (final r in rows) _keyed(r)]),
          ],
        ),
      ),
      (
        'plain list',
        (rows) => GlassPlainList(
          sections: [
            GlassPlainListSection(children: [for (final r in rows) _keyed(r)]),
          ],
        ),
      ),
    ]) {
      testWidgets('a $name keeps its rows\' state as rows come and go', (
        t,
      ) async {
        await t.pumpWidget(_app(list(['a', 'b'])));
        final b = _state(t, 'b');
        await t.pumpWidget(_app(list(['a', 'b', 'c'])));
        expect(_state(t, 'b'), same(b), reason: 'appended');
        await t.pumpWidget(_app(list(['b', 'c'])));
        expect(_state(t, 'b'), same(b), reason: 'first removed');
      }, variant: TargetPlatformVariant.only(platform));
    }
  }

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('disclosure rows keep their state as rows are appended', (
    t,
  ) async {
    Widget app(List<String> rows) => _app(
      GlassDisclosureGroup(
        label: const Text('More'),
        initiallyExpanded: true,
        children: [for (final r in rows) _keyed(r)],
      ),
    );
    await t.pumpWidget(app(['a']));
    final a = _state(t, 'a');
    await t.pumpWidget(app(['a', 'b']));
    expect(_state(t, 'a'), same(a));
  }, variant: ios);

  Future<void> activate(WidgetTester t, String label) async {
    Focus.of(t.element(find.text(label))).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
  }

  testWidgets('expanding by keyboard keeps the focus', (t) async {
    await t.pumpWidget(
      _app(
        const GlassDisclosureGroup(
          label: Text('More'),
          children: [Text('child')],
        ),
      ),
    );
    await activate(t, 'More');
    expect(find.text('child'), findsOneWidget);
    expect(Focus.of(t.element(find.text('More'))).hasPrimaryFocus, isTrue);
  }, variant: ios);

  testWidgets('selecting a sidebar row by keyboard keeps the focus', (t) async {
    String? selected;
    await t.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => GlassSidebarList<String>(
            selection: selected,
            onSelectionChanged: (v) => setState(() => selected = v),
            sections: const [
              GlassSidebarSection(
                items: [
                  GlassSidebarItem(value: 'a', title: Text('Inbox')),
                  GlassSidebarItem(value: 'b', title: Text('Sent')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    await activate(t, 'Inbox');
    expect(selected, 'a');
    expect(Focus.of(t.element(find.text('Inbox'))).hasPrimaryFocus, isTrue);
  }, variant: ios);
}
