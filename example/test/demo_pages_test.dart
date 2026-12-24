// Every demo page at phone and tablet size, light and dark, both reading
// directions, and text at twice the size: no overflow or other error.
import 'package:adaptive_liquid_glass/glass_testing.dart';
import 'package:adaptive_liquid_glass_example/components_demo.dart';
import 'package:adaptive_liquid_glass_example/control_group_demo.dart';
import 'package:adaptive_liquid_glass_example/demo.dart';
import 'package:adaptive_liquid_glass_example/gallery.dart';
import 'package:adaptive_liquid_glass_example/glass_transition_demo.dart';
import 'package:adaptive_liquid_glass_example/inspector_safe_area_page_demo.dart';
import 'package:adaptive_liquid_glass_example/more_controls_demo.dart';
import 'package:adaptive_liquid_glass_example/more_widgets_demo.dart';
import 'package:adaptive_liquid_glass_example/plain_list_demo.dart';
import 'package:adaptive_liquid_glass_example/quick_start.dart';
import 'package:adaptive_liquid_glass_example/sidebar_list_demo.dart';
import 'package:adaptive_liquid_glass_example/split_view_demo.dart';
import 'package:adaptive_liquid_glass_example/text_selection_demo.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Pages that sit under this test's `MaterialApp`.
const _pages = <String, Widget>{
  'demo': Demo(),
  'gallery': Gallery(),
  'quick start': QuickStartScreen(),
  'components': ComponentsDemo(),
  'control group': ControlGroupDemo(),
  'glass transition': GlassTransitionDemo(),
  'bottom action bar': BottomActionBarDemo(),
  'inspector': InspectorDemo(),
  'safe area bar': SafeAreaBarDemo(),
  'page view': PageViewDemo(),
  'more controls': MoreControlsDemo(),
  'more widgets': MoreWidgetsDemo(),
  'form': FormDemo(),
  'sliver refresh': SliverRefreshDemo(),
  'plain list': PlainListDemoPage(),
  'sidebar list': SidebarListDemo(),
};

/// Demos that bring their own app: they follow the system settings.
const _apps = <String, Widget>{
  'split view': SplitViewDemo(),
  'text selection': TextSelectionDemo(),
};

const _sizes = {'phone': Size(375, 812), 'tablet': Size(1024, 1366)};

void main() {
  tearDown(GlassTesting.reset);

  for (final MapEntry(key: name, value: page) in {
    ..._pages,
    ..._apps,
  }.entries) {
    testWidgets(
      '$name lays out',
      (t) async {
        GlassTesting.setUp(
          iosMajorVersion: defaultTargetPlatform == TargetPlatform.iOS
              ? 18
              : null,
        );
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        final failures = <String>[];
        for (final MapEntry(key: device, value: size) in _sizes.entries) {
          for (final dark in [false, true]) {
            for (final rtl in [false, true]) {
              for (final scale in [1.0, 2.0]) {
                final label =
                    '$device ${dark ? 'dark' : 'light'} '
                    '${rtl ? 'RTL' : 'LTR'} x$scale';
                t.view.physicalSize = size;
                t.platformDispatcher.platformBrightnessTestValue = dark
                    ? Brightness.dark
                    : Brightness.light;
                t.platformDispatcher.textScaleFactorTestValue = scale;
                await t.pumpWidget(
                  _apps.containsKey(name)
                      ? KeyedSubtree(key: ValueKey(label), child: page)
                      : MaterialApp(
                          key: ValueKey(label),
                          darkTheme: ThemeData(brightness: Brightness.dark),
                          builder: (context, child) => Directionality(
                            textDirection: rtl
                                ? TextDirection.rtl
                                : TextDirection.ltr,
                            child: child!,
                          ),
                          home: page,
                        ),
                );
                await t.pump(const Duration(seconds: 1));
                // Scroll down, so rows below the fold are laid out too.
                final scrollables = find.byType(Scrollable);
                if (scrollables.evaluate().isNotEmpty) {
                  for (var i = 0; i < 6; i++) {
                    await t.drag(
                      scrollables.first,
                      Offset(0, -size.height / 2),
                      warnIfMissed: false,
                    );
                    await t.pump(const Duration(milliseconds: 500));
                  }
                }
                Object? error;
                while ((error = t.takeException()) != null) {
                  failures.add('$label: ${'$error'.split('\n').first}');
                }
                await t.pumpWidget(const SizedBox());
                await t.pump(const Duration(seconds: 5));
              }
            }
          }
        }
        expect(failures, isEmpty, reason: failures.join('\n'));
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }
}
