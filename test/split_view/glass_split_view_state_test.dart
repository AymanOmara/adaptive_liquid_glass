import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Field extends StatefulWidget {
  const _Field();
  @override
  State<_Field> createState() => _FieldState();
}

class _FieldState extends State<_Field> {
  @override
  Widget build(BuildContext context) => const Text('field');
}

Widget _app(
  GlassSplitViewController c, {
  ScrollController? scroll,
  bool reduceMotion = false,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  home: GlassSplitView(
    controller: c,
    sidebar: Material(
      child: ListView(
        controller: scroll,
        children: [
          for (var i = 0; i < 60; i++) SizedBox(height: 44, child: Text('S$i')),
        ],
      ),
    ),
    detail: const Center(child: _Field()),
  ),
);

void _size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('compact: popping back keeps the sidebar where it was', (
    t,
  ) async {
    _size(t, const Size(400, 800));
    final c = GlassSplitViewController();
    final scroll = ScrollController();
    addTearDown(c.dispose);
    addTearDown(scroll.dispose);
    await t.pumpWidget(_app(c, scroll: scroll));
    scroll.jumpTo(500);
    await t.pump();
    c.showColumn(GlassSplitViewColumn.detail);
    await t.pumpAndSettle();
    expect(find.text('S12'), findsNothing);
    c.compactColumn = GlassSplitViewColumn.sidebar;
    await t.pumpAndSettle();
    expect(scroll.offset, 500);
  });

  testWidgets('a resize keeps the columns\' state', (t) async {
    _size(t, const Size(1000, 800));
    final c = GlassSplitViewController(
      compactColumn: GlassSplitViewColumn.detail,
    );
    addTearDown(c.dispose);
    await t.pumpWidget(_app(c));
    final before = t.state(find.byType(_Field));
    t.view.physicalSize = const Size(400, 800);
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Field)), same(before));
    t.view.physicalSize = const Size(1000, 800);
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Field)), same(before));
  });

  testWidgets('reduce motion: a compact push jumps', (t) async {
    _size(t, const Size(400, 800));
    final c = GlassSplitViewController();
    addTearDown(c.dispose);
    await t.pumpWidget(_app(c, reduceMotion: true));
    c.showColumn(GlassSplitViewColumn.detail);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    expect(t.getCenter(find.text('field')).dx, 200);
    expect(find.text('S0'), findsNothing);
  });

  testWidgets('wide: hiding the sidebar keeps its state', (t) async {
    _size(t, const Size(1000, 800));
    final c = GlassSplitViewController();
    final scroll = ScrollController(keepScrollOffset: false);
    addTearDown(c.dispose);
    addTearDown(scroll.dispose);
    await t.pumpWidget(_app(c, scroll: scroll));
    scroll.jumpTo(500);
    c.toggleSidebar();
    await t.pumpAndSettle();
    c.toggleSidebar();
    await t.pumpAndSettle();
    expect(scroll.offset, 500);
  });

  testWidgets('compact: a popped detail is discarded', (t) async {
    _size(t, const Size(400, 800));
    final c = GlassSplitViewController(
      compactColumn: GlassSplitViewColumn.detail,
    );
    addTearDown(c.dispose);
    await t.pumpWidget(_app(c));
    c.compactColumn = GlassSplitViewColumn.sidebar;
    await t.pumpAndSettle();
    expect(find.byType(_Field, skipOffstage: false), findsNothing);
  });
}
