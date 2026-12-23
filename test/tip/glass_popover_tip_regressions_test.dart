import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _anchor = SizedBox(width: 40, height: 40, child: Text('Anchor'));

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a tip waits until its page is on top', (t) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    final controller = GlassTipController(dismissed: true);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Center(
          child: GlassPopoverTip(
            tip: const GlassTip(title: Text('Tip title')),
            controller: controller,
            child: _anchor,
          ),
        ),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('Other page')),
    );
    await t.pumpAndSettle();
    controller.reset();
    await t.pumpAndSettle();
    expect(find.text('Tip title'), findsNothing);
    navigator.currentState!.pop();
    await t.pumpAndSettle();
    expect(find.text('Tip title'), findsOneWidget);
    expect(controller.isDismissed, isFalse);
  }, variant: ios);

  testWidgets('an open tip shows its new content', (t) async {
    shaderEnv();
    late StateSetter rebuild;
    var title = 'Old title';
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return GlassPopoverTip(
              tip: GlassTip(title: Text(title)),
              child: _anchor,
            );
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Old title'), findsOneWidget);
    rebuild(() => title = 'New title');
    await t.pumpAndSettle();
    expect(find.text('New title'), findsOneWidget);
  }, variant: ios);
}
