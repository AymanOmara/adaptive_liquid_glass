# Medium post — adaptive_liquid_glass 0.9.2

Publish on Thursday 7 January 2027, after the LinkedIn, X and Reddit posts,
and submit it to the "Flutter Community" publication. The earlier article told
the measurement story; this one is a hands-on tutorial, so it brings in new
readers instead of repeating itself.

- Tags: Flutter, iOS, Liquid Glass, Mobile Development, Dart
- Cover image: `screenshots/showcase-light.png`
- Images in the body: upload the files named in the [Image: …] lines.

---

# Give Your Flutter App the iOS 26 Liquid Glass Look in 10 Minutes

### Real Liquid Glass on iOS 26, a matching shader on older iPhones, Material 3 on Android. One API, no platform checks.

[Image: screenshots/showcase-light.png]

iOS 26 changed what a "native" iPhone app looks like. Tab bars float, buttons
are made of glass, sheets blur what's behind them. A Flutter app that still
uses `CupertinoTabBar` now looks a generation old next to the apps around it.

I wrote [adaptive_liquid_glass](https://pub.dev/packages/adaptive_liquid_glass)
to fix that. In
[my last article](https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63)
I explained how I measured it against SwiftUI, pixel by pixel. This one is
practical: we'll build a small screen with a glass navigation bar, a tab bar,
controls, a sheet and a toast.

## What you get on each platform

| Platform | What you get |
|---|---|
| iOS 26 and later | SwiftUI's own Liquid Glass, in platform views behind your widgets |
| iOS 15 to 25 | A fragment-shader glass tuned to match SwiftUI's |
| Android | Material 3 surfaces and widgets |
| Web and desktop | The same Material 3 path, with no native code |

You write one widget tree. The package picks the right look, so your code
never checks the platform.

## Step 1: Install

```yaml
dependencies:
  adaptive_liquid_glass: ^0.9.2
  material_ui: ^1.11.1
  cupertino_ui: ^1.1.7
```

You need Flutter 3.47 or later. The package builds on `material_ui` and
`cupertino_ui`, so import those instead of the deprecated
`package:flutter/material.dart`. `dart fix --apply` migrates an existing app.

## Step 2: Your first glass button

```dart
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  await AdaptiveLiquidGlass.initialize(); // optional: preloads the shaders
  runApp(const MaterialApp(home: Scaffold(body: Center(child: Hello()))));
}

class Hello extends StatelessWidget {
  const Hello({super.key});

  @override
  Widget build(BuildContext context) => GlassButton(
    onPressed: () => showGlassAlert(context: context, title: 'Hello, glass'),
    child: const Text('Tap me'),
  );
}
```

That's all the setup. There's no theme to configure and no
`Platform.isIOS`. On iOS the button is Liquid Glass and the alert is iOS 26's
alert. On Android they're a Material 3 button and an `AlertDialog`.

## Step 3: Glass on any widget, in one line

```dart
const Text('Hello').glassEffect(padding: const EdgeInsets.all(12));
```

`glassEffect` mirrors SwiftUI's `.glassEffect()`. Text and icons on glass get
a readable colour automatically, like SwiftUI's vibrant labels.

For more control, use `LiquidGlass`:

```dart
LiquidGlass(
  glass: Glass.regular.tint(Colors.blue),
  shape: const GlassShape.rect(20),
  padding: const EdgeInsetsDirectional.all(16),
  onPressed: () {}, // makes it a button
  child: const Text('Continue'),
)
```

There are presets for the common cases: `Glass.regular`, `Glass.clear` for
photos and video, `Glass.smoke`, `Glass.accent` and `Glass.tinted(color)`.

## Step 4: Group glass that sits together

Put glass shapes that sit next to each other in one `GlassGroup`. It's
SwiftUI's `GlassEffectContainer`: the shapes share one backdrop and can
blend into each other.

```dart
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
        shape: const GlassShape.circle(),
        padding: const EdgeInsets.all(14),
        onPressed: () {},
        child: const Icon(CupertinoIcons.add),
      ),
    ],
  ),
)
```

Grouping also matters for speed. On iOS 26 each group hosts one native view,
so twenty chips should share one group, not create twenty views.

## Step 5: A full screen

`GlassScaffold` takes a navigation bar, a tab bar and a floating button, and
lays your content out behind them so the glass has something to refract.

```dart
GlassScaffold(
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
      GlassTabBarItem(icon: CupertinoIcons.bell_fill, label: 'Alerts', badge: '3'),
      GlassTabBarItem(icon: CupertinoIcons.gear_solid, label: 'Settings'),
    ],
    selectedIndex: _tab,
    onSelected: (i) => setState(() => _tab = i),
  ),
  body: Builder(
    // The Builder's context sees the bars' insets, so the list starts below
    // the navigation bar and scrolls behind the glass.
    builder: (context) => ListView(
      padding: MediaQuery.paddingOf(context)
          .add(const EdgeInsetsDirectional.all(20)),
      children: [
        GlassToggle(value: _wifi, onChanged: (v) => setState(() => _wifi = v)),
        GlassSlider(value: _volume, onChanged: (v) => setState(() => _volume = v)),
      ],
    ),
  ),
)
```

Press and drag across the tab bar and you get the iOS 26 lens: it grows,
follows your finger and settles on the tab you release on. Here it is beside
SwiftUI's own `TabView`:

[Image: screenshots/tabbar-compare.gif]

SwiftUI is on top; the two Flutter versions, native and shader, are below it.

## Step 6: Sheets, alerts and toasts

```dart
showGlassSheet<void>(
  context: context,
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  builder: (context) => const Center(child: Text('Drag between detents')),
);
```

The sheet opens at half height and drags to full height or down to close,
like a SwiftUI sheet with detents. `showGlassAlert` and `showGlassToast` work
the same way: one call, the right look on each platform.

[Image: screenshots/components-demo.gif]

Light and dark mode come for free. The glass re-tints when the system
appearance changes, with nothing to wire up.

## What's in the box

There are more than 90 components: navigation and tab bars, toolbars, sheets,
alerts, dialogs, menus, context menus, pickers, segmented controls, sliders,
toggles, steppers, search fields, lists, toasts and more. The
[README](https://github.com/AymanOmara/adaptive_liquid_glass#which-widget)
has a "Which widget?" table that maps each SwiftUI component to its Flutter
equivalent.

## The honest part

- Custom tab bars use the Flutter renderer. The native lens lacks the stock
  bar's refracted rim, which needs a private iOS view.
- The iOS look on Android is opt-in and needs Impeller. Without it, glass
  falls back to a frosted blur.
- It's tested on iOS 26.4. iOS 27 hasn't been tested yet.

The full list, with measurements, is in the
[known limitations](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/known-limitations.md).

## Try it

```bash
flutter pub add adaptive_liquid_glass
```

- pub.dev: https://pub.dev/packages/adaptive_liquid_glass
- GitHub: https://github.com/AymanOmara/adaptive_liquid_glass
- A complete small app: `example/lib/quick_start.dart`

If it saves you time, a star on GitHub or a
[sponsorship](https://github.com/sponsors/AymanOmara) keeps it going. I'm also
open to Flutter iOS work: if your app needs to feel native on iOS 26, reach
out.

Which component should I build next? Tell me in the responses.
