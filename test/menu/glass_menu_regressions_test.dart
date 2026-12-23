import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a tap outside while the menu closes keeps the choice', (
    t,
  ) async {
    shaderEnv();
    var copied = 0;
    await t.pumpWidget(
      appHost(
        GlassMenuButton(
          items: [GlassMenuItem(label: 'Copy', onSelected: () => copied++)],
        ),
      ),
    );
    await t.tap(find.byType(GlassButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Copy'));
    await t.pump(const Duration(milliseconds: 30));
    await t.tapAt(const Offset(5, 590));
    await t.pumpAndSettle();
    expect(copied, 1);
  }, variant: ios);

  testWidgets('open() while the menu closes opens it again', (t) async {
    shaderEnv();
    final controller = GlassMenuController();
    await t.pumpWidget(
      appHost(
        GlassMenuButton(
          controller: controller,
          items: [GlassMenuItem(label: 'Copy', onSelected: () {})],
        ),
      ),
    );
    controller.open();
    await t.pumpAndSettle();
    controller.close();
    await t.pump(const Duration(milliseconds: 30));
    expect(controller.isOpen, isFalse);
    controller.open();
    await t.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    expect(find.text('Copy'), findsOneWidget);
  }, variant: ios);

  testWidgets('an open submenu survives a rebuild with new items', (t) async {
    shaderEnv();
    late StateSetter rebuild;
    var round = 0;
    final chosen = <int>[];
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            final now = round;
            return GlassMenuButton(
              items: [
                GlassMenuItem.submenu(
                  label: 'Sort By',
                  items: [
                    GlassMenuItem(
                      label: 'Name $now',
                      onSelected: () => chosen.add(now),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    await t.tap(find.byType(GlassButton));
    await t.pumpAndSettle();
    await t.tap(find.text('Sort By'));
    await t.pumpAndSettle();
    expect(find.text('Name 0'), findsOneWidget);
    rebuild(() => round = 1);
    await t.pumpAndSettle();
    expect(find.text('Name 1'), findsOneWidget);
    await t.tap(find.text('Name 1'));
    await t.pumpAndSettle();
    expect(chosen, [1]);
  }, variant: ios);
}
