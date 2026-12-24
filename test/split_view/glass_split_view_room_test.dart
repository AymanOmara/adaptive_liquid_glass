import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Future<void> _pump(WidgetTester t, Size size, GlassSplitViewController c) {
  shaderEnv();
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  return t.pumpWidget(
    MaterialApp(
      home: GlassSplitView(
        controller: c,
        sidebar: const Text('Boxes'),
        content: const Text('Mails'),
        detail: Column(
          children: [
            GlassSplitViewSidebarButton(controller: c),
            const SizedBox(key: Key('detail'), width: double.infinity),
          ],
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());
  final detail = find.byKey(const Key('detail'));

  testWidgets('three columns in portrait leave out the sidebar', (t) async {
    final c = GlassSplitViewController();
    addTearDown(c.dispose);
    await _pump(t, const Size(744, 1133), c);
    await t.pumpAndSettle();
    expect(find.text('Boxes').hitTestable(), findsNothing);
    expect(find.text('Mails').hitTestable(), findsOneWidget);
    expect(t.getSize(detail).width, 744 - 320);

    // The button shows it, and the detail moves aside at a phone's width.
    await t.tap(find.bySemanticsLabel('Show Sidebar'));
    await t.pumpAndSettle();
    expect(find.text('Boxes').hitTestable(), findsOneWidget);
    expect(t.getSize(detail).width, 320);
    expect(t.getRect(detail).right, greaterThan(744));
    expect(t.takeException(), isNull);

    c.toggleSidebar();
    await t.pumpAndSettle();
    expect(find.text('Boxes').hitTestable(), findsNothing);
  }, variant: ios);

  testWidgets('and in landscape all three show', (t) async {
    final c = GlassSplitViewController();
    addTearDown(c.dispose);
    await _pump(t, const Size(1366, 1024), c);
    await t.pumpAndSettle();
    expect(find.text('Boxes').hitTestable(), findsOneWidget);
    expect(find.bySemanticsLabel('Hide Sidebar'), findsOneWidget);
  }, variant: ios);

  testWidgets('a toast on Android shows once, not in every column', (t) async {
    shaderEnv();
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: GlassSplitView(
          sidebar: Scaffold(body: Text('Boxes')),
          detail: Scaffold(body: Text('Mail')),
        ),
      ),
    );
    showGlassToast(t.element(find.text('Mail')), message: 'Sent');
    await t.pump();
    expect(find.text('Sent'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 5));
  }, variant: android);
}
