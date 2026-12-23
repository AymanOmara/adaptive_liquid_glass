import 'dart:async';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/swipe/swipe_action_button.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

Widget _row(
  String name,
  VoidCallback onDelete, {
  Future<bool> Function()? confirm,
  bool actions = true,
}) => GlassSwipeActions(
  key: ValueKey(name),
  trailing: [
    if (actions)
      GlassSwipeAction(
        icon: CupertinoIcons.trash,
        label: 'Delete',
        destructive: true,
        confirm: confirm,
        onPressed: onDelete,
      ),
  ],
  child: SizedBox(height: 60, child: Center(child: Text(name))),
);

Widget _app(List<Widget> rows, {ScrollController? controller}) => MaterialApp(
  home: Scaffold(
    body: ListView(controller: controller, children: rows),
  ),
);

Finder _delete = find.byWidgetPredicate(
  (w) => w is SwipeActionButton && w.action.label == 'Delete',
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a tap during a full swipe does not delete twice', (t) async {
    var deleted = 0;
    await t.pumpWidget(_app([_row('A', () => deleted++)]));
    await t.fling(find.text('A'), const Offset(-650, 0), 3000);
    await t.pump(const Duration(milliseconds: 16));
    await t.pump(const Duration(milliseconds: 16));
    await t.tap(_delete, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(deleted, 1);
  });

  testWidgets('a second tap while confirming does not ask again', (t) async {
    var asked = 0;
    var deleted = 0;
    final answer = Completer<bool>();
    await t.pumpWidget(
      _app([
        _row(
          'A',
          () => deleted++,
          confirm: () {
            asked++;
            return answer.future;
          },
        ),
      ]),
    );
    await t.drag(find.text('A'), const Offset(-150, 0));
    await t.pumpAndSettle();
    await t.tap(_delete);
    await t.pump();
    await t.tap(_delete);
    await t.pump();
    answer.complete(true);
    await t.pumpAndSettle();
    expect(asked, 1);
    expect(deleted, 1);
  });

  testWidgets('removing the open row while another closes does not throw', (
    t,
  ) async {
    await t.pumpWidget(_app([_row('A', () {}), _row('B', () {})]));
    await t.drag(find.text('B'), const Offset(-150, 0));
    await t.pumpAndSettle();
    final g = await t.startGesture(t.getCenter(find.text('A')));
    await g.moveBy(const Offset(-40, 0));
    await g.moveBy(const Offset(-40, 0));
    await t.pump(const Duration(milliseconds: 16));
    // A is dragged, B is closing: A leaves the list.
    await t.pumpWidget(_app([_row('B', () {})]));
    expect(t.takeException(), isNull);
    await g.up();
    await t.pumpAndSettle();
  });

  testWidgets('shrinking a scrolled list of rows does not throw', (t) async {
    final c = ScrollController();
    addTearDown(c.dispose);
    Widget list(int n) =>
        _app([for (var i = 0; i < n; i++) _row('R$i', () {})], controller: c);
    await t.pumpWidget(list(30));
    c.jumpTo(c.position.maxScrollExtent);
    await t.pumpAndSettle();
    await t.pumpWidget(list(15));
    expect(t.takeException(), isNull);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('actions taken away while open close the row', (t) async {
    await t.pumpWidget(_app([_row('A', () {})]));
    final rest = t.getCenter(find.text('A'));
    await t.drag(find.text('A'), const Offset(-150, 0));
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('A')).dx, lessThan(rest.dx));
    await t.pumpWidget(_app([_row('A', () {}, actions: false)]));
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('A')), rest);
  });
}
