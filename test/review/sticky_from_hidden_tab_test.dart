import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

/// A tab: a list of native glass, or a page with a shader button of its own.
Widget _tabs(int index) => host(
  IndexedStack(
    index: index,
    children: const [
      SingleChildScrollView(
        child: SizedBox(
          height: 2000,
          child: Align(
            alignment: Alignment.topLeft,
            child: LiquidGlass(child: SizedBox(width: 90, height: 40)),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomRight,
        child: LiquidGlass(
          mode: GlassRenderMode.shader,
          child: SizedBox(width: 56, height: 56),
        ),
      ),
    ],
  ),
);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump();
  }
}

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // The hidden tab's group measures too: the other tab's shader glass lies
  // over its (laid out, unpainted) scroll view, and the answer sticks.
  testWidgets('visiting a tab with shader glass leaves the list tab native', (
    t,
  ) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(_tabs(0));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
    await t.pumpWidget(_tabs(1));
    await _settle(t);
    await t.pumpWidget(_tabs(0));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);
}
