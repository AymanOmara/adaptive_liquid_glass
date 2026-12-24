import 'dart:async';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/swipe/swipe_action_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

GlassSwipeAction _action(
  String label, {
  VoidCallback? onPressed,
  Future<bool> Function()? confirm,
  bool destructive = false,
}) => GlassSwipeAction(
  icon: CupertinoIcons.trash,
  label: label,
  destructive: destructive,
  confirm: confirm,
  onPressed: onPressed ?? () {},
);

Widget _row(String name, List<GlassSwipeAction> trailing) => GlassSwipeActions(
  key: ValueKey(name),
  trailing: trailing,
  child: SizedBox(height: 60, child: Center(child: Text(name))),
);

Widget _app(List<Widget> rows, {double textScale = 1}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: ListView(children: rows)),
    ),
  ),
);

Finder _button(String label) => find.byWidgetPredicate(
  (w) => w is SwipeActionButton && w.action.label == label,
);

Future<void> _fullSwipe(WidgetTester t, String name) async {
  await t.fling(find.text(name), const Offset(-650, 0), 3000);
  await t.pump();
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a row removed while it collapses still runs its action', (
    t,
  ) async {
    var deleted = 0;
    await t.pumpWidget(
      _app([
        _row('A', [
          _action('Delete', destructive: true, onPressed: () => deleted++),
        ]),
      ]),
    );
    await _fullSwipe(t, 'A');
    await t.pump(const Duration(milliseconds: 32));
    expect(deleted, 0, reason: 'still collapsing');
    await t.pumpWidget(_app(const []));
    await t.pumpAndSettle();
    expect(deleted, 1);
  });

  testWidgets('a row removed while it slides away still runs its action', (
    t,
  ) async {
    var archived = 0;
    await t.pumpWidget(
      _app([
        _row('A', [_action('Archive', onPressed: () => archived++)]),
      ]),
    );
    await _fullSwipe(t, 'A');
    await t.pumpWidget(_app(const []));
    await t.pumpAndSettle();
    expect(archived, 1);
  });

  testWidgets('a row removed while confirming still runs a confirmed action', (
    t,
  ) async {
    var deleted = 0;
    final answer = Completer<bool>();
    await t.pumpWidget(
      _app([
        _row('A', [
          _action(
            'Delete',
            confirm: () => answer.future,
            onPressed: () => deleted++,
          ),
        ]),
      ]),
    );
    await t.drag(find.text('A'), const Offset(-150, 0));
    await t.pumpAndSettle();
    await t.tap(_button('Delete'));
    await t.pumpWidget(_app(const []));
    answer.complete(true);
    await t.pumpAndSettle();
    expect(deleted, 1);
  });

  testWidgets('a kept item comes back after a destructive full swipe', (
    t,
  ) async {
    await t.pumpWidget(
      _app([
        _row('A', [_action('Delete', destructive: true)]),
      ]),
    );
    await _fullSwipe(t, 'A');
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(GlassSwipeActions)).height, 60);
  });

  testWidgets('touching other rows leaves a collapsing row alone', (t) async {
    await t.pumpWidget(
      _app([
        _row('A', [_action('Delete', destructive: true)]),
        _row('B', [_action('Flag')]),
      ]),
    );
    await _fullSwipe(t, 'A');
    await t.pump(const Duration(milliseconds: 32));
    final gesture = await t.startGesture(t.getCenter(find.text('B')));
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-40, 0));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    // Still out past the start edge, not springing back.
    expect(t.getCenter(find.text('A')).dx, lessThan(0));
    await gesture.up();
    await t.pumpAndSettle();
  });

  testWidgets('two fingers on two rows leave only one row open', (t) async {
    await t.pumpWidget(
      _app([
        _row('A', [_action('Delete')]),
        _row('B', [_action('Flag')]),
      ]),
    );
    final restA = t.getCenter(find.text('A'));
    final a = await t.startGesture(restA);
    await a.moveBy(const Offset(-40, 0));
    await a.moveBy(const Offset(-40, 0));
    final b = await t.startGesture(t.getCenter(find.text('B')), pointer: 7);
    await b.moveBy(const Offset(-40, 0));
    await b.moveBy(const Offset(-40, 0));
    await b.moveBy(const Offset(-40, 0));
    await a.moveBy(const Offset(-60, 0));
    await a.up();
    await b.up();
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('A')), restA);
    expect(_button('Flag'), findsOneWidget);
  });

  testWidgets('actions changed while open resize the open row', (t) async {
    final one = [_action('Delete')];
    final two = [_action('Delete'), _action('Flag')];
    Future<double> openAt(List<GlassSwipeAction> actions) async {
      await t.pumpWidget(_app(const []));
      await t.pumpWidget(_app([_row('A', actions)]));
      await t.drag(find.text('A'), const Offset(-190, 0));
      await t.pumpAndSettle();
      return t.getCenter(find.text('A')).dx;
    }

    final withOne = await openAt(one);
    final withTwo = await openAt(two);
    await t.pumpWidget(_app([_row('A', one)]));
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('A')).dx, moreOrLessEquals(withOne));
    await t.pumpWidget(_app([_row('A', two)]));
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('A')).dx, moreOrLessEquals(withTwo));
    expect(_button('Flag'), findsOneWidget);
  });

  testWidgets('open actions stay on screen at a large text size', (t) async {
    await t.pumpWidget(
      _app([
        _row('A', [_action('Delete'), _action('Archive'), _action('Flag')]),
      ], textScale: 3),
    );
    await t.drag(find.text('A'), const Offset(-500, 0));
    await t.pumpAndSettle();
    for (final label in ['Delete', 'Archive', 'Flag']) {
      expect(t.getRect(_button(label)).left, greaterThanOrEqualTo(0));
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('a list tile row offers the swipe actions to assistive tech', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      _app([
        GlassSwipeActions(
          trailing: [_action('Delete')],
          child: GlassListTile(title: const Text('A'), onTap: () {}),
        ),
      ]),
    );
    final node = t.getSemantics(find.text('A'));
    final ids = node.getSemanticsData().customSemanticsActionIds ?? const [];
    expect([
      for (final id in ids) CustomSemanticsAction.getAction(id)!.label,
    ], contains('Delete'));
    semantics.dispose();
  });
}
