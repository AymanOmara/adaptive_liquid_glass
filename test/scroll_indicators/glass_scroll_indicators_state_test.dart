import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('hiding the indicators keeps the scroll position', (t) async {
    Widget app(GlassScrollIndicatorVisibility v) => MaterialApp(
      home: Scaffold(
        body: GlassScrollIndicators(
          visibility: v,
          child: ListView(children: const [SizedBox(height: 2000)]),
        ),
      ),
    );
    ScrollPosition position() =>
        t.state<ScrollableState>(find.byType(Scrollable)).position;
    await t.pumpWidget(app(GlassScrollIndicatorVisibility.automatic));
    position().jumpTo(300);
    await t.pumpWidget(app(GlassScrollIndicatorVisibility.never));
    expect(position().pixels, 300);
    await t.pumpWidget(app(GlassScrollIndicatorVisibility.visible));
    expect(position().pixels, 300);
    await t.pumpAndSettle();
  });
}
