// Wirdi gap 5: a sheet whose list hands drags to the sheet.
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _listKey = Key('list');

Future<void> _open(
  WidgetTester t, {
  List<GlassSheetDetent> detents = const [
    GlassSheetDetent.medium,
    GlassSheetDetent.large,
  ],
}) async {
  t.view.physicalSize = const Size(402, 874);
  t.view.devicePixelRatio = 1;
  t.view.padding = const FakeViewPadding(top: 62, bottom: 34);
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showGlassScrollableSheet<void>(
              context: context,
              detents: detents,
              builder: (context, controller) => ListView.builder(
                key: _listKey,
                controller: controller,
                itemCount: 60,
                itemBuilder: (context, i) =>
                    SizedBox(height: 44, child: Text('Row $i')),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

double _scrolled(WidgetTester t) =>
    t.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  group('glass', () {
    Rect sheet(WidgetTester t) => t.getRect(find.byType(GlassSheet));

    testWidgets('dragging the list up grows the sheet before scrolling', (
      t,
    ) async {
      shaderEnv();
      await _open(t);
      expect(sheet(t).top, moreOrLessEquals(874 - 459, epsilon: 0.5));
      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, -300),
        const Duration(milliseconds: 600),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(62), reason: 'large');
      expect(_scrolled(t), 0, reason: 'the list waited for the sheet');

      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, -300),
        const Duration(milliseconds: 600),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(62));
      expect(_scrolled(t), greaterThan(100), reason: 'now the list scrolls');
    }, variant: ios);

    testWidgets('one long drag up grows the sheet, then scrolls the list', (
      t,
    ) async {
      shaderEnv();
      await _open(t);
      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, -500),
        const Duration(milliseconds: 1500),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(62));
      expect(_scrolled(t), greaterThan(0));
    }, variant: ios);

    testWidgets('a scrolled list scrolls back before the sheet moves', (
      t,
    ) async {
      shaderEnv();
      await _open(t);
      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, -700),
        const Duration(milliseconds: 1500),
      );
      await t.pumpAndSettle();
      final scrolled = _scrolled(t);
      expect(scrolled, greaterThan(100));
      await t.timedDrag(
        find.byKey(_listKey),
        const Offset(0, 80),
        const Duration(milliseconds: 600),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(62), reason: 'still large');
      expect(_scrolled(t), lessThan(scrolled));
    }, variant: ios);

    testWidgets('with the list at its top, a drag down shrinks the sheet', (
      t,
    ) async {
      shaderEnv();
      await _open(t);
      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, -300),
        const Duration(milliseconds: 600),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(62));
      await t.timedDrag(
        find.text('Row 2'),
        const Offset(0, 250),
        const Duration(milliseconds: 600),
      );
      await t.pumpAndSettle();
      expect(sheet(t).top, moreOrLessEquals(874 - 459, epsilon: 0.5));
    }, variant: ios);

    testWidgets('a fling down from the lowest detent closes it', (t) async {
      shaderEnv();
      await _open(t, detents: const [GlassSheetDetent.medium]);
      await t.fling(find.text('Row 2'), const Offset(0, 300), 1500);
      await t.pumpAndSettle();
      expect(find.byType(GlassSheet), findsNothing);
    }, variant: ios);
  });

  group('Material', () {
    testWidgets('a DraggableScrollableSheet on the detents', (t) async {
      shaderEnv();
      await _open(t);
      final sheet = t.widget<DraggableScrollableSheet>(
        find.byType(DraggableScrollableSheet),
      );
      expect(sheet.maxChildSize, 1);
      expect(sheet.minChildSize, moreOrLessEquals(459 / 812, epsilon: 0.01));
      expect(sheet.initialChildSize, sheet.minChildSize);
      expect(sheet.snap, isTrue);
      expect(find.text('Row 0'), findsOneWidget);
      expect(find.byType(GlassSheet), findsNothing);
    }, variant: android);
  });
}
