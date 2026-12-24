import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _page = ValueKey('page');
const _card = ValueKey('card');

Widget _source([Key? key]) => GlassZoomSource(
  key: key,
  id: 'a',
  child: const SizedBox(
    width: 100,
    height: 100,
    child: ColoredBox(key: _card, color: Color(0xFF0000FF)),
  ),
);

GlassZoomPageRoute<void> _route() => GlassZoomPageRoute<void>(
  sourceId: 'a',
  builder: (_) => const SizedBox.expand(key: _page, child: Text('Detail')),
);

double _cardOpacity(WidgetTester t) => t
    .widget<Opacity>(
      find
          .ancestor(
            of: find.byKey(_card, skipOffstage: false),
            matching: find.byType(Opacity, skipOffstage: false),
          )
          .first,
    )
    .opacity;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  final navigator = GlobalKey<NavigatorState>();

  Future<void> open(WidgetTester t, Widget home) async {
    shaderEnv();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(body: home),
      ),
    );
    navigator.currentState!.push(_route());
    await t.pumpAndSettle();
  }

  testWidgets('the screen underneath shows behind a dragged page', (t) async {
    await open(t, Center(child: _source()));
    expect(find.byKey(_card), findsNothing);
    final g = await t.startGesture(const Offset(400, 200));
    await g.moveBy(const Offset(0, 20));
    await g.moveBy(const Offset(0, 80));
    await t.pump();
    expect(find.byKey(_card), findsOneWidget);
    // Springing back covers it again.
    await t.pump(const Duration(milliseconds: 200));
    await g.up();
    await t.pumpAndSettle();
    expect(find.text('Detail'), findsOneWidget);
    expect(find.byKey(_card), findsNothing);
  }, variant: ios);

  testWidgets('a source rebuilt while the page is open is zoomed back into', (
    t,
  ) async {
    final top = ValueNotifier(false);
    addTearDown(top.dispose);
    await open(
      t,
      ValueListenableBuilder(
        valueListenable: top,
        builder: (_, value, _) => Align(
          alignment: value ? Alignment.topLeft : Alignment.bottomRight,
          child: _source(ValueKey(value)),
        ),
      ),
    );
    top.value = true;
    await t.pump();
    navigator.currentState!.pop();
    await t.pump();
    expect(_cardOpacity(t), 0, reason: 'the page is still in its place');
    await t.pump(const Duration(milliseconds: 390));
    expect(t.getRect(find.byKey(_page)).center.dx, lessThan(200));
    await t.pumpAndSettle();
    expect(_cardOpacity(t), 1);
  }, variant: ios);

  testWidgets('a page popped after a rotation lands on its source', (t) async {
    addTearDown(t.view.reset);
    await open(t, Align(alignment: Alignment.bottomRight, child: _source()));
    t.view.physicalSize = const Size(1800, 2400);
    await t.pumpAndSettle();
    navigator.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 395));
    final page = t.getRect(find.byKey(_page));
    expect(page.center.dx, closeTo(550, 15));
    expect(page.center.dy, closeTo(750, 15));
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('a nested navigator removed with its page shows the source '
      'outside it again', (t) async {
    shaderEnv();
    final shown = ValueNotifier(true);
    addTearDown(shown.dispose);
    final inner = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            _source(),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: shown,
                builder: (_, value, _) => value
                    ? Navigator(
                        key: inner,
                        onGenerateRoute: (_) => MaterialPageRoute<void>(
                          builder: (_) => const Text('Home'),
                        ),
                      )
                    : const Text('Gone'),
              ),
            ),
          ],
        ),
      ),
    );
    for (final wait in [50, 1000]) {
      inner.currentState!.push(_route());
      await t.pump();
      await t.pump(Duration(milliseconds: wait));
      expect(_cardOpacity(t), 0);
      shown.value = false;
      await t.pump();
      expect(t.takeException(), isNull);
      await t.pump();
      expect(_cardOpacity(t), 1);
      shown.value = true;
      await t.pumpAndSettle();
    }
  }, variant: ios);
}
