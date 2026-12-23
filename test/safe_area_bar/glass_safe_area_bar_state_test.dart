import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a bottom bar keeps its text when the page reaches its end', (
    t,
  ) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GlassSafeAreaBar(
            edge: GlassSafeAreaEdge.bottom,
            bar: const Material(child: TextField()),
            child: ListView(
              controller: c,
              children: const [SizedBox(height: 2000)],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'draft');
    c.jumpTo(c.position.maxScrollExtent);
    await t.pumpAndSettle();
    expect(find.text('draft'), findsOneWidget);
    c.jumpTo(0);
    await t.pumpAndSettle();
    expect(find.text('draft'), findsOneWidget);
  });

  testWidgets('a bar does not count the safe area it sits inside again', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(padding: EdgeInsets.only(bottom: 30)),
          child: GlassSafeAreaBar(
            edge: GlassSafeAreaEdge.bottom,
            bar: SafeArea(child: SizedBox(key: Key('bar'), height: 40)),
            child: SizedBox.expand(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.getRect(find.byKey(const Key('bar'))).bottom, 600 - 30);
  });
}
