import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a toolbar never used can be removed', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GlassKeyboardToolbar(
            children: [Text('Done')],
            child: TextField(),
          ),
        ),
      ),
    );
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(t.takeException(), isNull);
  });

  testWidgets('under a nested navigator the bar still rests on the keyboard', (
    t,
  ) async {
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // Resizes above the keyboard, and the nested overlay with it.
          body: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) => const Material(
                child: GlassKeyboardToolbar(
                  children: [Text('Done')],
                  child: TextField(autofocus: true),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    expect(t.getRect(find.text('Done')).bottom, closeTo(500, 30));
  });
}
