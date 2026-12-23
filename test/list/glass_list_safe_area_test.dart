import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A landscape phone's side insets.
Widget _app(Widget child) => MaterialApp(
  home: MediaQuery(
    data: const MediaQueryData(padding: EdgeInsets.symmetric(horizontal: 59)),
    child: Material(child: child),
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('a form keeps clear of the side insets', (t) async {
    await t.pumpWidget(
      _app(
        const GlassForm(
          children: [
            GlassListSection(
              margin: EdgeInsets.zero,
              children: [GlassListTile(title: Text('Row'))],
            ),
          ],
        ),
      ),
    );
    final r = t.getRect(find.byType(GlassListSection));
    expect(r.left, 59);
    expect(r.right, 800 - 59);
  }, variant: ios);

  testWidgets('a compact sidebar list keeps clear of the side insets', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        const GlassSidebarList<int>(
          sections: [
            GlassSidebarSection(
              items: [GlassSidebarItem(value: 1, title: Text('Row'))],
            ),
          ],
        ),
      ),
    );
    final r = t.getRect(find.byType(GlassListTile));
    expect(r.left, greaterThanOrEqualTo(59));
    expect(r.right, lessThanOrEqualTo(800 - 59));
  }, variant: ios);
}
