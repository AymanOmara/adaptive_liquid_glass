import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _host(void Function(BuildContext) open) => MaterialApp(
  home: Scaffold(
    body: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => open(context),
          child: const Text('Open'),
        ),
      ),
    ),
  ),
);

double _height(WidgetTester t) => t.getSize(find.byType(GlassSheet)).height;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('initialDetent indexes detents as they were given', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _host(
        (context) => showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.large, GlassSheetDetent.medium],
          builder: (_) => const Text('Body'),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    // Index 0 is large; the test screen is 600 tall.
    expect(_height(t), greaterThan(500));
  }, variant: ios);

  testWidgets('it keeps its detent when the screen is resized', (t) async {
    shaderEnv();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 900);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _host(
        (context) => showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
          builder: (_) => const Text('Body'),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final portrait = _height(t);
    t.view.physicalSize = const Size(900, 400);
    await t.pumpAndSettle();
    final landscape = _height(t);
    expect(landscape, lessThan(portrait * 0.7));
    t.view.physicalSize = const Size(400, 900);
    await t.pumpAndSettle();
    expect(_height(t), moreOrLessEquals(portrait));
  }, variant: ios);

  testWidgets('releasing a drag on a sheet already popped keeps the page', (
    t,
  ) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Text('Home')),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showGlassSheet<void>(
              context: context,
              builder: (_) => const SizedBox(height: 300, child: Text('Body')),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final drag = await t.startGesture(t.getCenter(find.text('Body')));
    await drag.moveBy(const Offset(0, 40));
    await drag.moveBy(const Offset(0, 200));
    await t.pump();
    // The app closes the sheet itself, mid-drag.
    navigator.currentState!.pop();
    await t.pump(const Duration(milliseconds: 20));
    await drag.up();
    await t.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
  }, variant: ios);
}
