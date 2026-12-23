import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a count appearing keeps the child\'s state', (t) async {
    Widget app(int n) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: GlassBadge.count(
            count: n,
            child: const SizedBox(width: 80, child: TextField()),
          ),
        ),
      ),
    );
    await t.pumpWidget(app(0));
    await t.enterText(find.byType(TextField), 'kept');
    final before = t.getRect(find.byType(TextField));
    await t.pumpWidget(app(3));
    expect(find.text('kept'), findsOneWidget);
    expect(t.getRect(find.byType(TextField)), before);
    await t.pumpWidget(app(0));
    expect(find.text('kept'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
