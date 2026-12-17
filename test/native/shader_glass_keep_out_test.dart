import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/native/native_glass_layer.dart';
import 'package:adaptive_liquid_glass/src/native/shader_glass_keep_out.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'native_glass_layer_test.dart' show host, iosEnv, mockNative;

/// A bar of shader glass pinned to the bottom, as a floating tab bar.
Widget _shaderBar() => Positioned(
  left: 0,
  right: 0,
  bottom: 0,
  child: LiquidGlassTheme(
    data: const LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
    child: const LiquidGlass(child: SizedBox(height: 60, width: 400)),
  ),
);

/// A native glass circle, [bottom] px above the screen's bottom edge.
Widget _nativeButton({required double bottom}) => Positioned(
  left: 150,
  bottom: bottom,
  child: const LiquidGlass(
    shape: GlassShape.circle(),
    child: SizedBox(width: 56, height: 56),
  ),
);

void main() {
  const group = Rect.fromLTWH(300, 700, 56, 56);
  const full = EdgeInsets.all(kNativeOverhang);

  test('full overhang with nothing to keep out of', () {
    expect(nativeOverhangFor(group, const []), full);
  });

  test('a far rect does not trim', () {
    expect(nativeOverhangFor(group, const [Rect.fromLTWH(0, 0, 50, 50)]), full);
  });

  test('a bar below trims only the bottom to the gap', () {
    final o = nativeOverhangFor(group, const [Rect.fromLTWH(0, 766, 402, 62)]);
    expect(o, const EdgeInsets.fromLTRB(24, 24, 24, 10));
  });

  test('a bar right below trims the bottom to zero', () {
    final o = nativeOverhangFor(group, const [Rect.fromLTWH(0, 756, 402, 62)]);
    expect(o.bottom, 0);
    expect(o.top, kNativeOverhang);
  });

  test('a diagonal rect trims the side that keeps more overhang', () {
    // 20 to the right, 5 below: trimming right keeps 20.
    final o = nativeOverhangFor(group, const [Rect.fromLTWH(376, 761, 40, 40)]);
    expect(o, const EdgeInsets.fromLTRB(24, 24, 20, 24));
  });

  test('an overlapping rect is left alone', () {
    expect(
      nativeOverhangFor(group, const [Rect.fromLTWH(310, 710, 10, 10)]),
      full,
    );
  });

  testWidgets('registry notifies after the frame and clears', (t) async {
    final k = ShaderGlassKeepOut.instance;
    var n = 0;
    void l() => n++;
    k.addListener(l);
    final owner = Object();
    k.report(owner, const Rect.fromLTWH(0, 0, 10, 10));
    expect(n, 0);
    await t.pump();
    expect(n, 1);
    expect(k.rects, contains(const Rect.fromLTWH(0, 0, 10, 10)));
    k.report(owner, null);
    await t.pump();
    expect(n, 2);
    expect(k.rects, isEmpty);
    k.removeListener(l);
  });

  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump();
    await t.pump();
  }

  testWidgets('a native view clear of shader glass stays native', (t) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(
      host(Stack(children: [_shaderBar(), _nativeButton(bottom: 200)])),
    );
    await settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);

  testWidgets('a native view over shader glass draws shader glass', (t) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(
      host(Stack(children: [_shaderBar(), _nativeButton(bottom: 30)])),
    );
    await settle(t);
    expect(find.byType(UiKitView), findsNothing);
  }, variant: ios);
}
