import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // On a short screen both detents clamp to the same height; _follow then
  // takes the first of the two as the one the sheet rests at.
  testWidgets('a large sheet is large again after rotating there and back', (
    t,
  ) async {
    shaderEnv();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    late BuildContext page;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            page = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    showGlassSheet<void>(
      context: page,
      detents: const [GlassSheetDetent.height(500), GlassSheetDetent.large],
      initialDetent: 1,
      builder: (_) => const SizedBox.expand(),
    );
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(GlassSheet)).height, 844);
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(GlassSheet)).height, 390);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(GlassSheet)).height, 844);
  }, variant: ios);
}
