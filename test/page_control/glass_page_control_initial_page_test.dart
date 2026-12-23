import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('the dots start on the controller\'s initial page', (t) async {
    final controller = PageController(initialPage: 2);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GlassPageView(
            controller: controller,
            children: const [Text('one'), Text('two'), Text('three')],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('three'), findsOneWidget);
    expect(
      t.getSemantics(find.byType(GlassPageControl)),
      isSemantics(value: '3 of 3'),
    );
  });

  testWidgets('a control above its pages starts on their page', (t) async {
    final controller = PageController(initialPage: 1);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GlassPageControl(count: 3, controller: controller),
              Expanded(
                child: PageView(
                  controller: controller,
                  children: const [Text('one'), Text('two'), Text('three')],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.byType(GlassPageControl)),
      isSemantics(value: '2 of 3'),
    );
  });
}
