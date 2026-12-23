import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('pages removed while moving to one of them', (t) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    Widget app(int n) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            GlassPageControl(count: n, controller: controller),
            Expanded(
              child: PageView(
                controller: controller,
                children: [for (var i = 0; i < n; i++) Text('page $i')],
              ),
            ),
          ],
        ),
      ),
    );
    await t.pumpWidget(app(5));
    await t.pump();
    final dots = t.getRect(find.byType(GlassPageControl));
    // Scrub to the last dot: the pages are still on their way.
    final g = await t.startGesture(dots.centerLeft + const Offset(4, 0));
    await g.moveTo(dots.centerRight - const Offset(4, 0));
    await g.up();
    await t.pumpWidget(app(2));
    expect(
      t.getSemantics(find.byType(GlassPageControl)),
      isSemantics(value: '2 of 2'),
    );
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('a page view\'s controller can be swapped', (t) async {
    final controller = PageController();
    addTearDown(controller.dispose);
    Widget app(PageController? c) => MaterialApp(
      home: GlassPageView(
        controller: c,
        children: const [Text('one'), Text('two'), Text('three')],
      ),
    );
    await t.pumpWidget(app(null));
    await t.pumpWidget(app(controller));
    controller.jumpToPage(2);
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.byType(GlassPageControl)),
      isSemantics(value: '3 of 3'),
    );
    await t.pumpWidget(app(null));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }, variant: ios);
}
