import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump();
  }
}

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  Widget app(GlassRenderMode mode) => host(
    LiquidGlassTheme(
      data: LiquidGlassThemeData(defaultMode: mode),
      child: const Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              child: SizedBox(
                height: 2000,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: LiquidGlass(child: SizedBox(width: 90, height: 40)),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: LiquidGlass(child: SizedBox(height: 60, width: 400)),
          ),
        ],
      ),
    ),
  );

  // While everything draws shader glass the bar "floats over" the list; the
  // latch then outlives the bar's own return to native.
  testWidgets('a theme back to native brings the list back too', (t) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(app(GlassRenderMode.auto));
    await _settle(t);
    expect(find.byType(UiKitView), findsNWidgets(2));
    await t.pumpWidget(app(GlassRenderMode.shader));
    await _settle(t);
    expect(find.byType(UiKitView), findsNothing);
    await t.pumpWidget(app(GlassRenderMode.auto));
    await _settle(t);
    expect(find.byType(UiKitView), findsNWidgets(2));
  }, variant: ios);

  testWidgets('forced Reduce Transparency off again does as well', (t) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(app(GlassRenderMode.auto));
    await _settle(t);
    expect(find.byType(UiKitView), findsNWidgets(2));
    AdaptiveLiquidGlass.reduceTransparency = true;
    await _settle(t);
    expect(find.byType(UiKitView), findsNothing);
    AdaptiveLiquidGlass.reduceTransparency = null;
    await _settle(t);
    expect(find.byType(UiKitView), findsNWidgets(2));
  }, variant: ios);
}
