import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/menu/glass_menu_panel.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // _anchorY is read once, when the menu opens. The follower moves with its
  // button, but MenuFit keeps shifting from the button's old place.
  testWidgets('an open menu stays on screen when the screen rotates', (
    t,
  ) async {
    shaderEnv();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final c = GlassMenuController();
    await t.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GlassMenuButton(
              controller: c,
              icon: CupertinoIcons.ellipsis,
              semanticLabel: 'More',
              items: [
                for (var i = 0; i < 3; i++)
                  GlassMenuItem(label: 'Row $i', onSelected: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    c.open();
    await t.pumpAndSettle();
    final before = t.getRect(find.byType(GlassMenuPanel));
    expect(before.top, greaterThanOrEqualTo(0));
    expect(before.bottom, lessThanOrEqualTo(844));
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    final after = t.getRect(find.byType(GlassMenuPanel));
    expect(after.top, greaterThanOrEqualTo(0));
    expect(after.bottom, lessThanOrEqualTo(390));
  }, variant: ios);
}
