# adaptive_liquid_glass example

A small app built from the package's main widgets: a navigation bar, a
floating tab bar with a badge, glass text, a merged pair of glass buttons, a
toggle, a slider, a sheet, a toast, an extended floating action button and a
`GlassAdaptive` that swaps in a plain Material card on Android. On iOS 26+
it is SwiftUI's own Liquid Glass, on older iOS the shader glass, and on
Android Material 3, with no platform checks in the code.

Run it from `example/`:

```sh
flutter run -t lib/quick_start.dart
```

More entry points:

- `flutter run`: a demo screen and a gallery of basic recipes
  (`lib/gallery.dart`).
- `flutter run -t lib/components_demo.dart`: most components on one screen.
- `flutter run -t lib/more_widgets_demo.dart`: `GlassBatch`, popover, menu
  controller, date wheel and calendar, `GlassForm`, `GlassGroupBox`,
  `GlassSymbol` and `SliverGlassRefresh`.
- `flutter run -t lib/more_controls_demo.dart`: paste button, toggle
  button and multi-date picker.
- `flutter run -t lib/control_group_demo.dart`,
  `lib/sidebar_list_demo.dart`, `lib/split_view_demo.dart`,
  `lib/plain_list_demo.dart`, `lib/text_selection_demo.dart`,
  `lib/glass_transition_demo.dart`: one component each.
- `flutter run -t lib/wirdi_gaps_demo.dart`: text alerts, time picker,
  scrollable sheet and toasts, in a `flutter/material` app.
- `flutter run -t lib/native_demo.dart`: SwiftUI's own glass (iOS 26+).
- `flutter run -t lib/edge_to_edge_demo.dart`: the edge-to-edge Material
  tab bar and `GlassLargeTitleScrollView`.

## `lib/quick_start.dart`

```dart
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

// A small app built from the package's main widgets, shown on pub.dev's
// Example tab: `flutter run -t lib/quick_start.dart`.
Future<void> main() async {
  await AdaptiveLiquidGlass.initialize();
  runApp(const QuickStartApp());
}

/// The app: one glass screen, light and dark.
class QuickStartApp extends StatelessWidget {
  /// Creates the app.
  const QuickStartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(),
      darkTheme: ThemeData(brightness: Brightness.dark),
      home: const QuickStartScreen(),
    );
  }
}

/// A screen with a navigation bar, a tab bar and a few glass controls.
class QuickStartScreen extends StatefulWidget {
  /// Creates the screen.
  const QuickStartScreen({super.key});

  @override
  State<QuickStartScreen> createState() => _QuickStartScreenState();
}

class _QuickStartScreenState extends State<QuickStartScreen> {
  int _tab = 0;
  bool _wifi = true;
  double _volume = 0.5;

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      navigationBar: GlassNavigationBar(
        title: const Text('Liquid Glass'),
        actions: [
          GlassButton.icon(
            onPressed: () => showGlassToast(
              context,
              message: 'Shared',
              icon: CupertinoIcons.checkmark_circle,
            ),
            icon: CupertinoIcons.share,
            semanticLabel: 'Share',
          ),
        ],
      ),
      tabBar: GlassTabBar(
        items: const [
          GlassTabBarItem(icon: CupertinoIcons.house_fill, label: 'Home'),
          GlassTabBarItem(
            icon: CupertinoIcons.bell_fill,
            label: 'Alerts',
            badge: '3',
          ),
          GlassTabBarItem(icon: CupertinoIcons.gear_solid, label: 'Settings'),
        ],
        selectedIndex: _tab,
        onSelected: (i) => setState(() => _tab = i),
      ),
      // A Material 3 extended FAB on Android, prominent glass on iOS.
      floatingActionButton: GlassFloatingActionButton.extended(
        onPressed: () => showGlassToast(
          context,
          message: 'New note',
          icon: CupertinoIcons.square_pencil,
        ),
        icon: CupertinoIcons.add,
        label: const Text('New'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/backgrounds/photo.png', fit: BoxFit.cover),
          Builder(
            // The body's padding includes the bars; read it below the
            // scaffold.
            builder: (context) => ListView(
              padding: MediaQuery.paddingOf(context)
                  .add(const EdgeInsetsDirectional.all(20)),
              children: [
                // Your own widget on the Material path, glass elsewhere.
                GlassAdaptive(
                  glass: const Text('Hello, glass')
                      .glassEffect(padding: const EdgeInsets.all(16)),
                  material: (context) => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Hello, Material'),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                GlassGroup(
                  spacing: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 12,
                    children: [
                      LiquidGlass(
                        shape: const GlassShape.circle(),
                        padding: const EdgeInsets.all(14),
                        onPressed: () {},
                        child: const Icon(CupertinoIcons.pencil),
                      ),
                      LiquidGlass(
                        glass: Glass.regular.tint(Colors.blue),
                        shape: const GlassShape.circle(),
                        padding: const EdgeInsets.all(14),
                        onPressed: () {},
                        child: const Icon(CupertinoIcons.add),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GlassToggle(
                  value: _wifi,
                  onChanged: (v) => setState(() => _wifi = v),
                ),
                const SizedBox(height: 20),
                GlassSlider(
                  value: _volume,
                  onChanged: (v) => setState(() => _volume = v),
                ),
                const SizedBox(height: 20),
                LiquidGlass(
                  shape: const GlassShape.rect(20),
                  padding: const EdgeInsetsDirectional.all(16),
                  onPressed: () => showGlassSheet<void>(
                    context: context,
                    detents: const [
                      GlassSheetDetent.medium,
                      GlassSheetDetent.large,
                    ],
                    builder: (context) =>
                        const Center(child: Text('Drag between detents')),
                  ),
                  child: const Text('Open a sheet'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```
