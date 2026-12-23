import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/layer/glass_layer.dart';
import 'package:adaptive_liquid_glass/src/native/shader_glass_keep_out.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

const _shader = LiquidGlass(
  mode: GlassRenderMode.shader,
  child: SizedBox(width: 200, height: 60),
);

const _native = LiquidGlass(child: SizedBox(width: 56, height: 56));

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() {
    GlassSharedLayer.debugEnabled = null;
    GlassPlatform.instance.debugReset();
  });

  /// Shows shader glass, hides it with [hide], and expects native glass in
  /// the same place to stay native; then shows it again.
  Future<void> check(
    WidgetTester t,
    Widget Function({required bool hidden}) shader, {
    Widget Function(Widget child)? wrap,
  }) async {
    iosEnv();
    mockNative(t);
    Widget tree({required bool hidden}) {
      final body = Stack(
        alignment: Alignment.center,
        children: [
          shader(hidden: hidden),
          if (hidden) _native,
        ],
      );
      return host(wrap == null ? body : wrap(body));
    }

    await t.pumpWidget(tree(hidden: false));
    await t.pumpAndSettle();
    expect(ShaderGlassKeepOut.instance.rects, hasLength(1));
    await t.pumpWidget(tree(hidden: true));
    await t.pumpAndSettle();
    expect(find.byType(UiKitView), findsOneWidget);
    expect(ShaderGlassKeepOut.instance.rects, isEmpty);
    await t.pumpWidget(tree(hidden: false));
    await t.pumpAndSettle();
    expect(ShaderGlassKeepOut.instance.rects, hasLength(1));
    await t.pumpWidget(const SizedBox());
    await t.pump();
    expect(ShaderGlassKeepOut.instance.rects, isEmpty);
  }

  Widget offstage({required bool hidden}) =>
      Offstage(offstage: hidden, child: _shader);

  Widget indexed({required bool hidden}) => IndexedStack(
    index: hidden ? 1 : 0,
    alignment: Alignment.center,
    children: const [_shader, SizedBox(width: 10, height: 10)],
  );

  testWidgets('glass gone Offstage keeps nothing out', (t) async {
    await check(t, offstage);
  }, variant: ios);

  testWidgets('glass in an inactive IndexedStack child keeps nothing out', (
    t,
  ) async {
    await check(t, indexed);
  }, variant: ios);

  // Its own repaint boundary comes back without the glass repainting.
  testWidgets('glass hidden inside a repaint boundary keeps nothing out', (
    t,
  ) async {
    await check(
      t,
      ({required hidden}) => Offstage(
        offstage: hidden,
        child: const RepaintBoundary(child: _shader),
      ),
    );
  }, variant: ios);

  Widget route(Widget child) =>
      Navigator(onDidRemovePage: (_) {}, pages: [_Page(child)]);

  testWidgets('hidden glass on the shared layer keeps nothing out', (t) async {
    GlassSharedLayer.debugEnabled = true;
    await check(t, offstage, wrap: route);
  }, variant: ios);

  testWidgets('an inactive tab on the shared layer keeps nothing out', (
    t,
  ) async {
    GlassSharedLayer.debugEnabled = true;
    await check(t, indexed, wrap: route);
  }, variant: ios);
}

class _Page extends Page<void> {
  const _Page(this.child);

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => PageRouteBuilder<void>(
    settings: this,
    pageBuilder: (context, _, _) =>
        (ModalRoute.of(context)!.settings as _Page).child,
  );
}
