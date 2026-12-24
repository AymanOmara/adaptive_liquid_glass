import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: child),
    ),
  ),
);

Finder _hairlines = find.byWidgetPredicate(
  (w) => w is PositionedDirectional && w.height == 1,
);

double _start(WidgetTester t) =>
    t.widget<PositionedDirectional>(_hairlines.first).start!;

Widget _toggle() => GlassToggleListTile(
  leading: const Icon(Icons.wifi),
  title: const Text('A'),
  value: true,
  onChanged: (_) {},
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a toggle row\'s hairline starts under its title', (t) async {
    await t.pumpWidget(
      _app(
        GlassListSection(
          children: [
            _toggle(),
            const GlassListTile(title: Text('B')),
          ],
        ),
      ),
    );
    expect(_start(t), 56);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a swipe row under a disclosure group does too', (t) async {
    await t.pumpWidget(
      _app(
        const GlassDisclosureGroup(
          label: Text('Group'),
          initiallyExpanded: true,
          children: [
            GlassSwipeActions(
              child: GlassListTile(leading: Icon(Icons.wifi), title: Text('A')),
            ),
            GlassListTile(title: Text('B')),
          ],
        ),
      ),
    );
    // The first hairline is under the group's label; the second under A.
    final line = t.widget<PositionedDirectional>(_hairlines.at(1));
    expect(line.start, 20 + 56);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a long value does not overflow its row', (t) async {
    await t.pumpWidget(
      _app(
        const GlassListSection(
          children: [
            GlassListTile(
              title: Text('Account'),
              value: 'a.very.long.address@subdomain.example.com',
              chevron: true,
            ),
          ],
        ),
        textScale: 2,
      ),
    );
    expect(t.takeException(), isNull);
    expect(t.getSize(find.text('Account')).width, greaterThan(100));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a long value does not overflow its Material row', (t) async {
    await t.pumpWidget(
      _app(
        const GlassListSection(
          mode: GlassRenderMode.material,
          children: [
            GlassListTile(
              title: Text('Account'),
              value: 'a.very.long.address@subdomain.example.com',
              chevron: true,
            ),
          ],
        ),
        textScale: 2,
      ),
    );
    expect(t.takeException(), isNull);
  });
}
