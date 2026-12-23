import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a drag released under another route springs back', (t) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => pushGlassZoom<void>(
                  context,
                  sourceId: 'a',
                  builder: (_) => const Center(child: Text('Detail')),
                ),
                child: const GlassZoomSource(id: 'a', child: Text('Open')),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final at = t.getRect(find.text('Detail'));
    final drag = await t.startGesture(at.center);
    await drag.moveBy(const Offset(0, 40));
    await drag.moveBy(const Offset(0, 250));
    await t.pump();
    navigator.currentState!.push(
      DialogRoute<void>(
        context: navigator.currentContext!,
        builder: (_) => const Text('Dialog'),
      ),
    );
    await t.pump();
    await drag.up();
    await t.pumpAndSettle();
    navigator.currentState!.pop();
    await t.pumpAndSettle();
    expect(t.getRect(find.text('Detail')), at);
  }, variant: ios);
}
