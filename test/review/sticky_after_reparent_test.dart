import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

const _bar = Positioned(
  left: 0,
  right: 0,
  bottom: 0,
  child: LiquidGlass(
    mode: GlassRenderMode.shader,
    child: SizedBox(height: 60, width: 400),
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

  // _GlassGroupState._underFloating is never cleared, not even when a
  // GlobalKey moves the group to a place no scroll view surrounds.
  testWidgets('glass moved out of the scroll view is native again', (t) async {
    iosEnv();
    mockNative(t);
    final glass = LiquidGlass(
      key: GlobalKey(),
      child: const SizedBox(width: 90, height: 40),
    );
    Widget app({required bool inside}) => host(
      Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              child: SizedBox(height: 2000, child: inside ? glass : null),
            ),
          ),
          if (!inside) Positioned(left: 20, top: 20, child: glass),
          _bar,
        ],
      ),
    );
    // Control: built there directly, it is native.
    await t.pumpWidget(app(inside: false));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
    await t.pumpWidget(app(inside: true));
    await _settle(t);
    expect(find.byType(UiKitView), findsNothing);
    await t.pumpWidget(app(inside: false));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);
}
