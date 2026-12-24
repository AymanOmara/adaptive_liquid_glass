import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void size(WidgetTester t, Size s) {
    t.view.physicalSize = s * t.view.devicePixelRatio;
    addTearDown(t.view.reset);
  }

  testWidgets('an open popover follows its anchor through a resize', (t) async {
    shaderEnv();
    size(t, const Size(800, 600));
    await t.pumpWidget(
      appHost(
        GlassPopoverAnchor(
          builder: (context, open) =>
              TextButton(onPressed: open, child: const Text('Open')),
          popoverBuilder: (_) => const SizedBox(width: 200, height: 60),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final bubble = find.byType(LiquidGlass);
    expect(t.getCenter(bubble).dx, moreOrLessEquals(400, epsilon: 1));
    size(t, const Size(400, 800));
    await t.pumpAndSettle();
    expect(t.getCenter(bubble).dx, moreOrLessEquals(200, epsilon: 1));
    expect(t.getRect(bubble).top, greaterThan(370));
  }, variant: ios);

  testWidgets('opening an open popover again shows only one', (t) async {
    shaderEnv();
    late VoidCallback open;
    await t.pumpWidget(
      appHost(
        GlassPopoverAnchor(
          builder: (context, o) {
            open = o;
            return const Text('Opener');
          },
          popoverBuilder: (_) => const Text('Inside'),
        ),
      ),
    );
    open();
    open();
    await t.pumpAndSettle();
    expect(find.text('Inside'), findsOneWidget);
  }, variant: ios);
}
