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

  // The keep-out rect includes the shadow margin, so shader glass at the
  // edge of the page sliding in reaches over this page's scroll view.
  testWidgets('a page sliding past leaves the list page native', (t) async {
    iosEnv();
    mockNative(t);
    final pages = PageController();
    addTearDown(pages.dispose);
    await t.pumpWidget(
      host(
        PageView(
          controller: pages,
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
              alignment: Alignment.bottomCenter,
              child: LiquidGlass(
                mode: GlassRenderMode.shader,
                child: SizedBox(width: double.infinity, height: 60),
              ),
            ),
          ],
        ),
      ),
    );
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
    // Peek at the next page, then let go back.
    pages.jumpTo(200);
    await _settle(t);
    pages.jumpTo(0);
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);
}
