import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _app(bool inspector) => MaterialApp(
  home: Scaffold(
    body: inspector
        ? GlassInspector(
            isPresented: true,
            inspector: (_) => const Text('Details'),
            child: const SizedBox.expand(),
          )
        : const Text('Gone'),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final frames in [1, 2]) {
    testWidgets('removed after $frames frames, it takes its sheet along', (
      t,
    ) async {
      shaderEnv();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(400, 700);
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(true));
      for (var i = 1; i < frames; i++) {
        await t.pump();
      }
      await t.pumpWidget(_app(false));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Details'), findsNothing);
      expect(find.text('Gone'), findsOneWidget);
    }, variant: ios);
  }
}
