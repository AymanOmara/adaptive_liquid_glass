import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('the sidebar-adaptable top bar keeps its labels at large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(834, 1194);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c)
              .copyWith(textScaler: const TextScaler.linear(3)),
          child: child!,
        ),
        home: GlassScaffold(
          tabBar: GlassTabBar(
            style: GlassTabBarStyle.sidebarAdaptable,
            items: const [
              GlassTabBarItem(icon: CupertinoIcons.house, label: 'Home'),
              GlassTabBarItem(icon: CupertinoIcons.book, label: 'Library'),
              GlassTabBarItem(icon: CupertinoIcons.gear, label: 'Settings'),
            ],
            selectedIndex: 0,
            onSelected: (_) {},
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.getSize(find.text('Library')).height, lessThan(30));
  });
}
