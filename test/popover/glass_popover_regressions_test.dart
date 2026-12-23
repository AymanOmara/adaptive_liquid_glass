import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _anchor() => Builder(
  builder: (context) => TextButton(
    onPressed: () => showGlassPopover<void>(
      context: context,
      builder: (_) =>
          const Padding(padding: EdgeInsets.all(16), child: Text('Popover')),
    ),
    child: const Text('Anchor'),
  ),
);

Finder _bubble() =>
    find.ancestor(of: find.text('Popover'), matching: find.byType(LiquidGlass));

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('in a nested navigator it still opens over its anchor', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.only(left: 300, top: 100),
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) =>
                    Align(alignment: Alignment.topCenter, child: _anchor()),
              ),
            ),
          ),
        ),
      ),
    );
    final anchor = t.getRect(find.byType(TextButton));
    await t.tap(find.text('Anchor'));
    await t.pumpAndSettle();
    final bubble = t.getRect(_bubble());
    expect(bubble.center.dx, moreOrLessEquals(anchor.center.dx));
    expect(bubble.top, moreOrLessEquals(anchor.top + 10));
  }, variant: ios);

  testWidgets('it stays above the keyboard', (t) async {
    shaderEnv();
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Align(alignment: Alignment.bottomCenter, child: _anchor()),
        ),
      ),
    );
    await t.tap(find.text('Anchor'), warnIfMissed: false);
    await t.pumpAndSettle();
    // 600 tall, a 300-pt keyboard.
    expect(t.getRect(_bubble()).bottom, lessThanOrEqualTo(300 - 10));
  }, variant: ios);

  testWidgets('with Reduce Motion it fades without scaling', (t) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(body: Center(child: _anchor())),
      ),
    );
    await t.tap(find.text('Anchor'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    final early = t.getRect(_bubble());
    await t.pumpAndSettle();
    expect(early.width, moreOrLessEquals(t.getRect(_bubble()).width));
  }, variant: ios);
}
