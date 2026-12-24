import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/native/native_glass_layer.dart';
import 'package:adaptive_liquid_glass/src/native/shader_glass_keep_out.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'native_glass_layer_test.dart' show host, iosEnv, mockNative;

/// A bar of shader glass pinned to the bottom, as a floating tab bar.
Widget _shaderBar() => const Positioned(
  left: 0,
  right: 0,
  bottom: 0,
  child: LiquidGlassTheme(
    data: LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
    child: LiquidGlass(child: SizedBox(height: 60, width: 400)),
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

  /// A scroll view of native glass with [over] floating over it.
  Widget scrolling(
    Widget over, {
    ScrollController? controller,
    Widget? inside,
    bool batch = false,
  }) {
    final chips = Column(
      children: [
        for (var i = 0; i < 4; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 300),
            child: LiquidGlass(child: SizedBox(width: 90, height: 40)),
          ),
        ?inside,
      ],
    );
    return host(
      Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              controller: controller,
              child: batch ? GlassBatch(child: chips) : chips,
            ),
          ),
          over,
        ],
      ),
    );
  }

  /// The native views asked for since [mockNative].
  List<Object?> countViews(WidgetTester t) {
    final created = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async {
        if (call.method == 'create') created.add(call.arguments);
        return null;
      },
    );
    return created;
  }

  for (final batch in [false, true]) {
    testWidgets('glass scrolling under a floating shader bar is shader glass '
        'from the start (batch: $batch)', (t) async {
      iosEnv();
      mockNative(t);
      final created = countViews(t);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await t.pumpWidget(
        scrolling(_shaderBar(), controller: scroll, batch: batch),
      );
      for (final at in [0.0, 200.0, 400.0, 0.0]) {
        scroll.jumpTo(at);
        for (var i = 0; i < 3; i++) {
          expect(find.byType(UiKitView), findsNothing);
          await t.pump();
        }
      }
      expect(created, isEmpty);
    }, variant: ios);
  }

  testWidgets('it stays shader glass while the bar is hidden', (t) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(scrolling(_shaderBar()));
    await settle(t);
    await t.pumpWidget(scrolling(const SizedBox()));
    await settle(t);
    expect(find.byType(UiKitView), findsNothing);
  }, variant: ios);

  testWidgets('shader glass that scrolls along leaves far glass native', (
    t,
  ) async {
    iosEnv();
    mockNative(t);
    await t.pumpWidget(
      scrolling(
        const SizedBox(),
        inside: const LiquidGlassTheme(
          data: LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
          child: LiquidGlass(child: SizedBox(width: 90, height: 40)),
        ),
      ),
    );
    await settle(t);
    expect(find.byType(UiKitView), findsNWidgets(4));
  }, variant: ios);

  for (final batch in [false, true]) {
    testWidgets('native glass beside shader glass that scrolls along is '
        'settled before it comes into view (batch: $batch)', (t) async {
      iosEnv();
      mockNative(t);
      final created = countViews(t);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      const chip = LiquidGlass(child: SizedBox(width: 90, height: 40));
      const row = Row(
        spacing: 8,
        children: [
          chip,
          LiquidGlassTheme(
            data: LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
            child: chip,
          ),
          chip,
        ],
      );
      await t.pumpWidget(
        host(
          SingleChildScrollView(
            controller: scroll,
            child: Column(
              children: [
                const SizedBox(height: 1000),
                batch ? const GlassBatch(child: row) : row,
                const SizedBox(height: 1000),
              ],
            ),
          ),
        ),
      );
      await settle(t);
      created.clear();
      for (final at in [600.0, 900.0, 0.0, 600.0]) {
        scroll.jumpTo(at);
        for (var i = 0; i < 4; i++) {
          await t.pump();
          expect(find.byType(UiKitView, skipOffstage: false), findsNothing);
        }
      }
      expect(created, isEmpty);
    }, variant: ios);
  }

  testWidgets('glass on a page over a shader bar stays native', (t) async {
    iosEnv();
    mockNative(t);
    Widget app({required bool sheet}) => host(
      Overlay.wrap(
        child: Stack(
          children: [
            _shaderBar(),
            if (sheet)
              OverlayPortal(
                controller: OverlayPortalController()..show(),
                overlayChildBuilder: (_) => const Positioned.fill(
                  child: SingleChildScrollView(
                    child: SizedBox(
                      height: 2000,
                      child: LiquidGlass(child: SizedBox(width: 90)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    await t.pumpWidget(app(sheet: false));
    await settle(t);
    await t.pumpWidget(app(sheet: true));
    await settle(t);
    expect(find.byType(UiKitView), findsOneWidget);
  }, variant: ios);

  testWidgets('a batch gives its glass back around shader glass', (t) async {
    iosEnv();
    mockNative(t);
    Widget app(GlassRenderMode mode) => host(
      GlassBatch(
        child: Column(
          children: [
            const LiquidGlass(child: SizedBox(width: 90, height: 40)),
            const SizedBox(height: 200),
            const LiquidGlass(child: SizedBox(width: 90, height: 40)),
            const SizedBox(height: 200),
            GlassGroup(
              mode: mode,
              child: const LiquidGlass(child: SizedBox(width: 90, height: 40)),
            ),
          ],
        ),
      ),
    );
    await t.pumpWidget(app(GlassRenderMode.native));
    await settle(t);
    // The batch's view and the explicit group's.
    expect(find.byType(UiKitView), findsNWidgets(2));
    await t.pumpWidget(app(GlassRenderMode.shader));
    await settle(t);
    // One view each for the two apart from the shader glass.
    expect(find.byType(UiKitView), findsNWidgets(2));
    final shader = t.getRect(find.byType(LiquidGlass).last);
    for (final e in find.byType(UiKitView).evaluate()) {
      final box = e.renderObject! as RenderBox;
      final view = box.localToGlobal(Offset.zero) & box.size;
      expect(view.overlaps(shader), isFalse);
    }
  }, variant: ios);
}
