import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _host(
  void Function(BuildContext) open, {
  bool disableAnimations = false,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
    child: child!,
  ),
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

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('dragged below its lowest detent, a sheet slides, not squeezes', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      _host(
        (context) => showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.height(300)],
          builder: (_) => const Column(
            children: [SizedBox(height: 200, child: Text('Body'))],
          ),
        ),
      ),
    );
    await t.tap(find.text('Open'));
    await t.pumpAndSettle();
    final rest = t.getRect(find.byType(GlassSheet));
    final drag = await t.startGesture(t.getCenter(find.text('Body')));
    await drag.moveBy(const Offset(0, 30));
    await drag.moveBy(const Offset(0, 250));
    await t.pump();
    final dragged = t.getRect(find.byType(GlassSheet));
    expect(dragged.height, rest.height);
    expect(dragged.top, greaterThan(rest.top + 200));
    await drag.up();
    await t.pumpAndSettle();
    expect(find.byType(GlassSheet), findsNothing);
  }, variant: ios);

  testWidgets('with Reduce Motion a sheet fades in where it rests', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _host(
        (context) => showGlassSheet<void>(
          context: context,
          builder: (_) => const SizedBox(height: 300, child: Text('Body')),
        ),
        disableAnimations: true,
      ),
    );
    await t.tap(find.text('Open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 10));
    final early = t.getTopLeft(find.byType(GlassSheet));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byType(GlassSheet)), early);
  }, variant: ios);
}
