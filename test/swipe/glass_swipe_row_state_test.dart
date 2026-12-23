import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

class _Child extends StatefulWidget {
  const _Child();
  @override
  State<_Child> createState() => _ChildState();
}

class _ChildState extends State<_Child> {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 60, child: Center(child: Text('A')));
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('the row keeps its state through a swipe and back', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              GlassSwipeActions(
                trailing: [
                  GlassSwipeAction(
                    icon: CupertinoIcons.trash,
                    label: 'Delete',
                    destructive: true,
                    onPressed: () {},
                  ),
                ],
                child: const _Child(),
              ),
            ],
          ),
        ),
      ),
    );
    final before = t.state(find.byType(_Child));
    await t.drag(find.text('A'), const Offset(-150, 0));
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Child)), same(before), reason: 'open');
    await t.tap(find.text('A'), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Child)), same(before), reason: 'closed');
    // A destructive full swipe the app declines to act on: the row returns.
    await t.fling(find.text('A'), const Offset(-650, 0), 3000);
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Child)), same(before), reason: 'returned');
  });
}
