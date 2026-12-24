import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// A landscape phone with a notch: 59-pt side safe areas.
const _side = 59.0;

Widget _app(
  Map<String, EdgeInsets> pads, {
  bool three = false,
  GlassRenderMode? mode,
  TextDirection direction = TextDirection.ltr,
  GlassSplitViewController? controller,
}) {
  Widget probe(String name) => Builder(
    builder: (context) {
      pads[name] = MediaQuery.paddingOf(context);
      return SizedBox.expand(key: ValueKey(name));
    },
  );
  return MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        padding: const EdgeInsets.symmetric(horizontal: _side),
        viewPadding: const EdgeInsets.symmetric(horizontal: _side),
      ),
      child: Directionality(textDirection: direction, child: child!),
    ),
    home: GlassSplitView(
      mode: mode,
      controller: controller,
      sidebar: probe('sidebar'),
      content: three ? probe('content') : null,
      detail: probe('detail'),
    ),
  );
}

/// The screen x of a column's content start and end, inside its padding.
(double, double) _span(
  WidgetTester t,
  Map<String, EdgeInsets> pads,
  String name,
) {
  final rect = t.getRect(find.byKey(ValueKey(name)));
  return (rect.left + pads[name]!.left, rect.right - pads[name]!.right);
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void landscape(WidgetTester t) {
    t.view.physicalSize = const Size(932, 430);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('glass two columns: each side inset applies once', (t) async {
    shaderEnv();
    landscape(t);
    final pads = <String, EdgeInsets>{};
    await t.pumpWidget(_app(pads));
    await t.pumpAndSettle();
    // The panel is 320 + 2 * 10 pt; the detail clears it, not the notch too.
    final (start, end) = _span(t, pads, 'detail');
    expect(start, closeTo(340, 1));
    expect(end, 932 - _side);
    // The sidebar clears the notch and takes no inset at its far side.
    expect(_span(t, pads, 'sidebar').$1, _side);
    expect(pads['sidebar']!.right, 0);
  }, variant: ios);

  testWidgets('glass two columns, RTL: mirrored', (t) async {
    shaderEnv();
    landscape(t);
    final pads = <String, EdgeInsets>{};
    await t.pumpWidget(_app(pads, direction: TextDirection.rtl));
    await t.pumpAndSettle();
    final (start, end) = _span(t, pads, 'detail');
    expect(end, closeTo(932 - 340, 1));
    expect(start, _side);
    expect(_span(t, pads, 'sidebar').$2, 932 - _side);
    expect(pads['sidebar']!.left, 0);
  }, variant: ios);

  testWidgets('three columns: only the outer edges are inset', (t) async {
    shaderEnv();
    landscape(t);
    final pads = <String, EdgeInsets>{};
    final controller = GlassSplitViewController(
      visibility: GlassSplitViewVisibility.all,
    );
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        pads,
        three: true,
        mode: GlassRenderMode.material,
        controller: controller,
      ),
    );
    await t.pumpAndSettle();
    expect((pads['sidebar']!.left, pads['sidebar']!.right), (_side, 0));
    expect((pads['content']!.left, pads['content']!.right), (0, 0));
    expect((pads['detail']!.left, pads['detail']!.right), (0, _side));
  }, variant: ios);

  testWidgets('a hidden sidebar hands its edge to the next column', (t) async {
    shaderEnv();
    landscape(t);
    final pads = <String, EdgeInsets>{};
    final controller = GlassSplitViewController(
      visibility: GlassSplitViewVisibility.detailOnly,
    );
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(pads, mode: GlassRenderMode.material, controller: controller),
    );
    await t.pumpAndSettle();
    expect((pads['detail']!.left, pads['detail']!.right), (_side, _side));
  }, variant: ios);
}
