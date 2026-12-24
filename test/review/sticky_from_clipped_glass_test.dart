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

  // Keep-out rects ignore clips: shader glass scrolled out of its own scroll
  // view still "floats over" whatever lies past that view's edge.
  testWidgets('shader glass clipped away above leaves the list below native', (
    t,
  ) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(
      host(
        const Column(
          children: [
            SizedBox(
              height: 150,
              child: SingleChildScrollView(
                child: Padding(
                  // Laid out 300 px down: never on screen.
                  padding: EdgeInsets.only(top: 300, bottom: 300),
                  child: LiquidGlass(
                    mode: GlassRenderMode.shader,
                    child: SizedBox(width: 90, height: 40),
                  ),
                ),
              ),
            ),
            Expanded(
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
          ],
        ),
      ),
    );
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);
}
