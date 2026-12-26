import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

// An app that keeps its items (const, or in a field) hands the bar the same
// objects at other positions when it adds, removes or moves a tab.

const _a = GlassTabBarItem(
  icon: CupertinoIcons.clock,
  activeIcon: CupertinoIcons.clock_fill,
  label: 'A',
);
const _b = GlassTabBarItem(
  icon: CupertinoIcons.clock,
  activeIcon: CupertinoIcons.clock_fill,
  label: 'B',
);
const _c = GlassTabBarItem(
  icon: CupertinoIcons.clock,
  activeIcon: CupertinoIcons.clock_fill,
  label: 'C',
);
const _d = GlassTabBarItem(
  icon: CupertinoIcons.clock,
  activeIcon: CupertinoIcons.clock_fill,
  label: 'D',
);

Future<void> _pumpBar(
  WidgetTester t,
  List<GlassTabBarItem> items,
  int selected,
) async {
  await t.pumpWidget(
    LiquidGlassTheme(
      data: const LiquidGlassThemeData(
        defaultMode: GlassRenderMode.shader,
        supportLiquidGlassOnAndroid: true,
      ),
      child: plainHost(
        GlassTabBar(
          mode: GlassRenderMode.shader,
          items: items,
          selectedIndex: selected,
          onSelected: (_) {},
        ),
        direction: TextDirection.ltr,
      ),
    ),
  );
  await t.pumpAndSettle();
}

double _x(WidgetTester t, String label) =>
    t.getCenter(find.text(label).first).dx;

void _expectOrder(WidgetTester t, List<String> labels) {
  expect(t.takeException(), isNull);
  for (final l in labels) {
    expect(find.text(l), findsWidgets, reason: 'tab $l');
  }
  final byX = [...labels]..sort((a, b) => _x(t, a).compareTo(_x(t, b)));
  expect(byX, labels);
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  final cases = <String, (List<GlassTabBarItem>, int)>{
    'removing the first tab': (const [_b, _c, _d], 0),
    'adding a tab in front': (const [_d, _a, _b, _c], 2),
    'moving tabs': (const [_c, _b, _a], 1),
  };
  for (final ios in const [26, 27]) {
    for (final MapEntry(key: name, value: (items, selected)) in cases.entries) {
      testWidgets('iOS $ios look: $name shows each tab in its place', (
        t,
      ) async {
        GlassPlatform.instance.debugEnvironment = GlassEnvironment(
          platform: TargetPlatform.android,
          iosMajorVersion: ios,
          reduceTransparency: false,
          shaderSupported: true,
        );
        await _pumpBar(
          t,
          name.startsWith('removing')
              ? const [_a, _b, _c, _d]
              : const [_a, _b, _c],
          1,
        );
        // B stays the selected tab.
        await _pumpBar(t, items, selected);
        _expectOrder(t, [for (final i in items) i.label]);
        // iOS 27's lens has active icons for every tab, out of sight.
        if (ios == 26) {
          final active = find.byIcon(CupertinoIcons.clock_fill);
          expect(active, findsWidgets);
          for (var i = 0; i < active.evaluate().length; i++) {
            expect(t.getCenter(active.at(i)).dx, closeTo(_x(t, 'B'), 2));
          }
        }
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }
  }
}
