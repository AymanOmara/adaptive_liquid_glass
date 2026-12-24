import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

const _chips = GlassBatch(
  child: Column(
    children: [
      LiquidGlass(child: SizedBox(width: 90, height: 40)),
      SizedBox(height: 100),
      LiquidGlass(child: SizedBox(width: 90, height: 40)),
      SizedBox(height: 100),
      LiquidGlass(child: SizedBox(width: 90, height: 40)),
    ],
  ),
);

const _shader = Align(
  alignment: Alignment.topLeft,
  child: LiquidGlass(
    mode: GlassRenderMode.shader,
    child: SizedBox(width: 800, height: 56),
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

  // NativeGlassBatch.close() is final, so shader glass that was over the
  // batch for a moment costs one platform view per glass from then on.
  testWidgets('a batch survives the visit of another tab', (t) async {
    iosEnv();
    mockNative(t);
    Widget app(int i) =>
        host(IndexedStack(index: i, children: const [_chips, _shader]));
    await t.pumpWidget(app(0));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
    await t.pumpWidget(app(1));
    await _settle(t);
    await t.pumpWidget(app(0));
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);

  testWidgets('a batch survives a page pushed over it and popped', (t) async {
    iosEnv();
    mockNative(t);
    final nav = GlobalKey<NavigatorState>();
    Route<void> route(Widget child) => PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, _, _) => child,
    );
    await t.pumpWidget(
      host(Navigator(key: nav, onGenerateRoute: (_) => route(_chips))),
    );
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
    nav.currentState!.push(route(_shader));
    await _settle(t);
    nav.currentState!.pop();
    await _settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);
}
