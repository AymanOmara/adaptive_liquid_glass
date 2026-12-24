import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _anchor = SizedBox(width: 40, height: 40, child: Text('Anchor'));

GlassPopoverTip _tip(String title, [GlassTipController? controller]) =>
    GlassPopoverTip(
      tip: GlassTip(title: Text(title)),
      controller: controller,
      child: _anchor,
    );

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  void size(WidgetTester t, Size s) {
    t.view.physicalSize = s * t.view.devicePixelRatio;
    addTearDown(t.view.reset);
  }

  testWidgets('an open tip follows its anchor through a resize', (t) async {
    shaderEnv();
    size(t, const Size(800, 600));
    await t.pumpWidget(appHost(_tip('One')));
    await t.pumpAndSettle();
    size(t, const Size(400, 800));
    await t.pumpAndSettle();
    expect(t.getRect(find.text('One')).left, lessThan(100));
    // Above the anchor, which is now at the middle of the taller screen.
    expect(t.getRect(find.text('One')).bottom, greaterThan(300));
  }, variant: ios);

  testWidgets('two tips eligible together show one at a time', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [_tip('One'), _tip('Two')],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsNothing);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    expect(find.text('Two'), findsOneWidget);
  }, variant: ios);

  testWidgets('removing the page under a tip does not dismiss it', (t) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    final controller = GlassTipController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Center(child: _tip('One', controller)),
      ),
    );
    await t.pumpAndSettle();
    navigator.currentState!.pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const Text('Signed out')),
      (_) => false,
    );
    await t.pumpAndSettle();
    expect(controller.isDismissed, isFalse);
  }, variant: ios);

  testWidgets('a controller swapped while open takes the close button', (
    t,
  ) async {
    shaderEnv();
    final first = GlassTipController();
    final second = GlassTipController();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    await t.pumpWidget(appHost(_tip('One', first)));
    await t.pumpAndSettle();
    await t.pumpWidget(appHost(_tip('One', second)));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Close').last);
    await t.pumpAndSettle();
    expect(second.isDismissed, isTrue);
    expect(first.isDismissed, isFalse);
    expect(find.text('One'), findsNothing);
  }, variant: ios);

  testWidgets('a tip on a hidden stack child waits for it', (t) async {
    shaderEnv();
    Widget stack(int index) => appHost(
      IndexedStack(index: index, children: [const Text('First'), _tip('One')]),
    );
    await t.pumpWidget(stack(0));
    await t.pumpAndSettle();
    expect(find.text('One'), findsNothing);
    await t.pumpWidget(stack(1));
    await t.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
  }, variant: ios);

  testWidgets('at text scale 3 the tip stays on screen', (t) async {
    shaderEnv();
    size(t, const Size(393, 700));
    t.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      appHost(
        Align(
          alignment: const Alignment(0, -0.5),
          child: GlassPopoverTip(
            tip: GlassTip(
              title: const Text('Add to favourites'),
              message: const Text('Favourites appear at the top of the list.'),
              actions: [GlassTipAction(label: 'Show me', onPressed: () {})],
            ),
            child: _anchor,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getRect(find.bySemanticsLabel('Close').last).top,
      greaterThanOrEqualTo(0),
    );
  }, variant: ios);

  testWidgets('a tip whose anchor is off the screen stays on it', (t) async {
    shaderEnv();
    size(t, const Size(400, 600));
    await t.pumpWidget(
      appHost(
        SingleChildScrollView(
          child: Column(children: [const SizedBox(height: 700), _tip('One')]),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.getRect(find.text('One')).bottom, lessThanOrEqualTo(600));
  }, variant: ios);
}
