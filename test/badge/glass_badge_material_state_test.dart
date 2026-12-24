import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a Material badge showing and hiding keeps the child\'s state', (
    t,
  ) async {
    Widget app(int n) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: GlassBadge.count(
            count: n,
            mode: GlassRenderMode.material,
            child: const SizedBox(width: 80, child: TextField()),
          ),
        ),
      ),
    );
    await t.pumpWidget(app(0));
    await t.enterText(find.byType(TextField), 'kept');
    final before = t.getRect(find.byType(TextField));
    await t.pumpWidget(app(3));
    await t.pumpAndSettle();
    expect(find.text('kept'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(t.getRect(find.byType(TextField)), before);
    // The badge sits on the child's top trailing corner.
    final badge = t.getCenter(find.text('3'));
    expect(badge.dx, greaterThan(before.center.dx));
    expect(badge.dy, lessThan(before.center.dy));
    await t.pumpWidget(app(0));
    await t.pumpAndSettle();
    expect(find.text('kept'), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });
}
