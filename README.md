# adaptive_liquid_glass

**Flutter Liquid Glass**: iOS 26 Liquid Glass for Flutter, measured against
SwiftUI, with Material 3 counterparts on Android, behind one API. App code never branches on platform.

- **iOS 26+:** SwiftUI's own Liquid Glass, pixel-identical to a SwiftUI app.
- **Older iOS:** a fragment-shader glass tuned to SwiftUI's.
- **Android:** a Material 3 surface (colours from your `Theme`, ink ripple
  for interactive glass). No glass code runs.
- **RTL-safe:** directional insets throughout; the light angle is not
  mirrored, matching iOS.

How it was built and measured:
[I Measured Apple's Liquid Glass Against SwiftUI, Pixel by Pixel — and Brought It to Flutter](https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63)
on Medium.

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/demo.gif" width="300" alt="Adaptive Liquid Glass demo on iOS 26" />
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar.gif" width="400" alt="GlassTabBar: press, tap and drag the lens across three tabs" />
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar-light.gif" width="400" alt="GlassTabBar in light mode: white glass bar with a blue tint on a white page" />
</p>

### Tab bar against SwiftUI

`GlassTabBar` recorded beside SwiftUI's own `TabView` on iOS 26.4: top row
SwiftUI, then this package in native mode, then in shader mode; light on the
left, dark on the right; press, drag and tap, aligned on the gesture's start.

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar-compare.gif" width="880" alt="GlassTabBar beside SwiftUI's TabView: press, drag and tap in light and dark, native and shader modes" />
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar-compare-slowmo.gif" width="880" alt="The same comparison at a quarter speed" />
</p>

Videos: [real time](https://github.com/AymanOmara/adaptive_liquid_glass/raw/main/screenshots/tabbar-compare.mp4),
[4x slow motion](https://github.com/AymanOmara/adaptive_liquid_glass/raw/main/screenshots/tabbar-compare-slowmo.mp4).

## Screenshots

The screenshot gallery shows the example app on iOS 26.4 in light and dark
modes. Plain backgrounds make the controls easier to inspect; photo backgrounds
show the glass effect over imagery.

**Light**

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-0.jpg" width="120" alt="light 0" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-1.jpg" width="120" alt="light 1" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-2.jpg" width="120" alt="light 2" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-3.jpg" width="120" alt="light 3" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-4.jpg" width="120" alt="light 4" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-5.jpg" width="120" alt="light 5" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-6.jpg" width="120" alt="light 6" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/light-7.jpg" width="120" alt="light 7" />
</p>

**Dark**

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-0.jpg" width="120" alt="dark 0" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-1.jpg" width="120" alt="dark 1" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-2.jpg" width="120" alt="dark 2" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-3.jpg" width="120" alt="dark 3" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-4.jpg" width="120" alt="dark 4" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-5.jpg" width="120" alt="dark 5" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-6.jpg" width="120" alt="dark 6" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/dark-7.jpg" width="120" alt="dark 7" />
</p>

**Overlays**

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/overlay-sheet-dark.jpg" width="160" alt="sheet" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/overlay-alert-dark.jpg" width="160" alt="alert" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/gallery/overlay-dialog-dark.jpg" width="160" alt="dialog" />
</p>

## Fidelity

The shipped glass constants are certified against Apple's SwiftUI
`.glassEffect` on the reference simulator (iPhone 17 Pro, iOS 26.4):

| path | result |
|---|---|
| Shader (iOS < 26, or `mode: shader`) | every scene at SSIM ≥ 0.95 (minimum 0.9525); 59/75 pass the strict bars (SSIM ≥ 0.97 and ΔE ≤ 2.0); median SSIM 0.983, median ΔE 1.19 |
| Native (iOS 26+, the default) | 75/75 at parity with SwiftUI (minimum SSIM 0.9996, maximum ΔE 0.05) |

Over 75 scenes (regular, clear and tinted glass; capsules, circles and
rounded rectangles; photo, text and gradient backgrounds; light and dark;
merged groups): **59/75 scenes pass** the official bars (SSIM ≥ 0.97,
CIEDE2000 ΔE ≤ 2.0), median SSIM 0.9830 / median ΔE 1.19, min SSIM 0.9525,
**0 scenes below SSIM 0.95** on the 75 in-set scenes (baseline
`build/fidelity/g8-3`). Model↔Flutter parity is 75/75.
The full per-scene record, diagnosis and known residuals:
`docs/superpowers/notes/fidelity-status.md`.

Press and morph motion uses SwiftUI's measured springs (press-in, release
and `.bouncy` morph) and a size-dependent press growth. To re-run, follow
`tool/fidelity/README.md`: capture both renderers with
`tool/fidelity/capture.sh build/fidelity/<run>` (setup and options
documented there), then score with
`tool/fidelity/.venv/bin/python tool/fidelity/compare.py build/fidelity/<run>`.

## Getting started

```yaml
dependencies:
  adaptive_liquid_glass: ^0.8.0
  material_ui: ^1.11.1
```

Requires Flutter 3.47 or later. The package builds on `material_ui` and
`cupertino_ui`, so import those, not the deprecated
`package:flutter/material.dart` / `cupertino.dart` (`dart fix --apply`
migrates an app).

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

That is all the setup there is: no theme and no platform checks. The
button is iOS 26 Liquid Glass on iOS and a Material 3 button on Android; the
alert is iOS 26's alert with an OK button, or an `AlertDialog`. Without
`initialize()` the shaders load on first use, and glass draws as a plain blur
for a frame or two before switching over in place.

A complete small app (navigation bar, tab bar, controls, sheet, toast) is
in [`example/lib/quick_start.dart`](example/lib/quick_start.dart); run it
with `flutter run -t lib/quick_start.dart` from `example/`. The
[Which widget?](#which-widget) table lists every component.

### One line

```dart
const Text('Hello').glassEffect(padding: const EdgeInsets.all(12));

// A glass button, also one line:
const Icon(Icons.add).glassEffect(onPressed: add);
```

`glassEffect` mirrors SwiftUI's `.glassEffect(_:in:)` and returns a
`LiquidGlass` widget. Text and icons on glass get a readable colour by
default, like SwiftUI's vibrant labels; colours you set yourself still win.

The full widget takes the same options and a few more:

```dart
LiquidGlass(
  glass: Glass.regular.tint(Colors.blue),   // default: Glass.regular
  shape: const GlassShape.rect(20),         // default: capsule
  padding: const EdgeInsetsDirectional.all(16),
  onPressed: () {},                         // makes it a button
  child: const Text('Continue'),
)
```

`Glass` has named presets when you don't want to compose one:

| Preset | Means |
|---|---|
| `Glass.regular` / `Glass.frosted` | standard frosted glass (the default) |
| `Glass.clear` / `Glass.crystal` | highly transparent, for photos and video |
| `Glass.smoke` | regular glass darkened with a smoke tint |
| `Glass.accent` | regular glass tinted iOS 26 system blue |
| `Glass.tinted(color)` | shorthand for `Glass.regular.tint(color)` |

Every preset still chains: `Glass.smoke.interactive()`.

With `onPressed` the glass is a button: it gets button semantics, takes
focus, answers Enter and Space, and its glass turns interactive (the press
stretch and light on iOS, the ripple on Android; the light is SwiftUI's,
measured: white over the whole shape plus a glow under the finger, on at
the touch and held 0.33 s past the release). Pass
`Glass.regular.interactive(false)` to keep the tap without the press
visuals.

### A group of buttons

Glass next to glass belongs in one `GlassGroup`, SwiftUI's
`GlassEffectContainer`. Members are drawn in one pass, sample the same
backdrop, and can blend and morph into each other.

```dart
GlassGroup(
  spacing: 16,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      LiquidGlass(
        shape: const GlassShape.circle(),
        padding: const EdgeInsets.all(14),
        onPressed: () {},
        child: const Icon(Icons.edit),
      ),
      LiquidGlass(
        shape: const GlassShape.circle(),
        padding: const EdgeInsets.all(14),
        onPressed: () {},
        child: const Icon(Icons.share),
      ),
    ],
  ),
)
```

Group repeated glass too. A `LiquidGlass` outside any `GlassGroup` gets a
group of its own, and on iOS 26 every group hosts its own native view, which
is costly to create. Twenty chips in a row, glass list rows or glass inside a
sheet's content each become a separate view unless one `GlassGroup` wraps
them; debug builds print a warning when more than 8 are alive at once.

To keep such glass separate but still share one native view, wrap it in a
`GlassBatch` (inside the scroll view, if it scrolls): nothing merges, the
shapes only share the view. Glass the batch could not draw as its own view
would (over a coloured or overlapping widget, partly clipped, rotated, in an
overlay) keeps its own view. `LiquidGlassThemeData(batchImplicitGroups: true)`
also places a batch in `GlassSheet` content and `GlassScaffold` bodies, and
lets a native `GlassGroup` take more than 16 members.

`spacing` is how close two shapes must be to flow together. The default, 0,
merges only shapes that touch, so a row of buttons stays a row of separate
buttons. Set it to at least the gap between them (here 12) for SwiftUI's
liquid blending.

### Theming and native mode

A `LiquidGlassTheme` is optional; without one the defaults apply.

```dart
LiquidGlassTheme(
  data: const LiquidGlassThemeData(
    defaultGlass: Glass.clear,  // glass for widgets that do not pick one
  ),
  child: MaterialApp(home: const HomePage()),
)
```

Glass and the text on it follow one brightness — the theme's (a
`MaterialApp` with no dark theme gets light glass on a dark system; set a
dark theme and the glass goes dark with it).

On iOS 26 and later, glass is SwiftUI's own Liquid Glass: each `GlassGroup`
hosts one `GlassEffectContainer` with a `.glassEffect` view per member in a
platform view behind its content, so it matches a SwiftUI app pixel for pixel
(including dark mode, tint, merging and Reduce Transparency, which SwiftUI
handles itself). There is no flag: the iOS version is read at startup, so the
first frame already uses it. Older iOS gets the shader. To force a path for
one subtree, pass `mode:` to `GlassGroup` or `LiquidGlass`
(`GlassRenderMode.auto`, `shader`, `native` or `material`); set
`defaultMode: GlassRenderMode.shader` in the theme to opt out of native glass
app-wide.

For function-style code that needs a boolean rather than a widget switch,
`GlassAdaptive.pathOf(context)` returns the `GlassEffectivePath` the
package would draw (native, shader, degraded, opaque or material) and
`GlassAdaptive.usesGlass(context)` whether it is glass, using the same
resolver as every widget.

### Android

On Android, and any platform other than iOS, `auto` renders Material 3
(on Android, see [the iOS look on Android](#the-ios-look-on-android) to opt
into the glass):

| Glass | Material 3 |
|---|---|
| `Glass.regular` | `surfaceContainerHigh`, elevation 1 |
| `Glass.clear` | `surfaceContainerLow` at 85 % opacity |
| `.tint(color)` | `primaryContainer` of `ColorScheme.fromSeed(color)` |
| `.interactive()` / `onPressed` | `InkWell` ripple |
| `GlassGroup` | layout only (no merging) |

Text and icons on the surface use its matching "on" colour (`onSurface`, or
the tint's `onPrimaryContainer`).

For a Material widget of your own, `GlassAdaptive` picks by render mode,
so app code never checks the platform:

```dart
GlassAdaptive(
  glass: GlassTabBar(items: items, selectedIndex: tab, onSelected: pick),
  material: (context) => NavigationBar(
    selectedIndex: tab,
    onDestinationSelected: pick,
    destinations: destinations,
  ),
)
```

The tab bar floats in a capsule on Android too. For Material 3's own
full-width bar, pass `materialStyle: GlassMaterialTabBarStyle.edgeToEdge`
(see [Tab bar](#tab-bar)).

The package has a small Kotlin plugin on Android for one job: the system
photo picker behind `GlassPhotosPicker` (see [Photos picker](#photos-picker)).
Everything else is drawn in Dart; it adds no Gradle dependencies and no
permissions.

#### The iOS look on Android

One switch: set `supportLiquidGlassOnAndroid` and `auto` draws the shader
glass on Android instead of Material 3. iOS is unchanged (SwiftUI's glass on
26+), other platforms keep Material, and a widget's own `mode:` still wins.

```dart
Future<void> main() async {
  // Optional: preloads the shaders, else the first frames draw a plain blur.
  await AdaptiveLiquidGlass.initialize(supportLiquidGlassOnAndroid: true);
  runApp(
    const LiquidGlassTheme(
      data: LiquidGlassThemeData(supportLiquidGlassOnAndroid: true),
      child: MaterialApp(home: HomePage()),
    ),
  );
}
```

Memory: under Impeller each shader backdrop renders full-screen offscreen
textures, about 110-200 MB of GPU memory each, so on Android all shader
glass of a route draws through one shared layer (one capture, one blur
per stratum of overlapping glass); see Known limitations. Devices
without shader support (not Impeller) get the frosted blur throughout.

`GlassScaffold` keeps that layer inside the page during transitions.
For routes using Flutter's `Scaffold`, use
`GlassLayerScope(child: Scaffold(...))` to keep batching while the page
zooms, fades or is snapshotted. Use `GlassOverlayContent` for later
non-glass siblings that overlap glass and need to stay above it.

`defaultMode: GlassRenderMode.shader` (with `initialize(mode:
GlassRenderMode.shader)`) forces the shader on every platform, iOS 26
included.

The example app's home page has an "iOS glass" toggle on Android; it also
takes `--dart-define=ANDROID_GLASS=true` (or `MODE=shader`, `material`) for
both the gallery and `lib/components_demo.dart`. Checked on an Android 15
emulator (Impeller, OpenGL ES): glass, sheets, dialogs, menus, popovers,
toasts, pickers, lists and the navigation bar render as on iOS. The shader
needs Impeller (Flutter's default on Android); without it the glass falls
back to a plain blur (see [Known limitations](#known-limitations)). Fonts,
scroll physics, the back gesture and haptics stay Android's.

## Which widget?

Every component is iOS 26's own on iOS and gets a Material 3 counterpart on
Android. All are in the example app's Gallery (`example/lib/gallery.dart`,
`flutter run -t lib/gallery.dart`).

| Widget / function | What it is | Material 3 on Android |
|---|---|---|
| `LiquidGlass`, `GlassEffect.glassEffect` | Glass behind any child; SwiftUI's `.glassEffect(_:in:)` | Surface (table above) |
| `Glass` | The material: `regular`, `clear`, `.tint()`, `.interactive()` | Variant mapping (table above) |
| `GlassShape` | The outline: capsule, circle, `rect(r)`, `concentric()` | Same shape as a border |
| `GlassGroup` | Neighbouring glass drawn in one pass; blends and morphs | Layout only (no merging) |
| `LiquidGlassTheme`, `LiquidGlassThemeData` | Optional app-wide defaults (`defaultGlass`, `defaultMode`, `lightAngle`, `androidShaderBudget`) | — |
| `GlassRenderMode` | Force `auto`, `shader`, `native` or `material` for a subtree | — |
| `AdaptiveLiquidGlass.initialize` | Optional: preload the shaders in `main()` | no-op |
| `AdaptiveLiquidGlass.reduceTransparency` | Override the system's Reduce Transparency (null follows it) | already opaque |
| `GlassAdaptive` | Your own widget on the Material path, the glass one elsewhere | your `material` builder |
| `GlassBackdropSource`, `GlassForeground` | Adaptive label colour over busy content | — |
| `GlassOverlayContent` | Content laid over glass from outside its group stays above it on Android's shared layer | — |
| `GlassSystemColors` | iOS 26's red, blue, orange and green | — |
| `GlassButton` (`+ .icon`), `GlassButtonRole`, `GlassButtonStyle`, `GlassButtonShape`, `GlassControlSize`, `GlassControlSizeScope` | SwiftUI's glass, prominent, bordered, borderless and plain buttons, roles, sizes, shapes, loading | `FilledButton` / `IconButton` / `TextButton` |
| `GlassFloatingActionButton` (`+ .extended`) | The screen's primary action: a large prominent glass circle, or capsule with a label | `FloatingActionButton` |
| `GlassBackButton` | Circular glass chevron that pops the route | `BackButton` |
| `GlassNavigationBar`, `SliverGlassNavigationBar`, `GlassScrollEdgeStyle` | Inline and large-title nav bars, no bar background; `scrollEdgeStyle` blurs content scrolled under | `AppBar` / `SliverAppBar.large` |
| `GlassLargeTitleScrollView` | Large-title bar over a body that scrolls itself (`ListView`, paged list), so the title still collapses | `SliverAppBar.large` in a `NestedScrollView` |
| `GlassScaffold`, `GlassBottomAccessory` | An iOS 26 screen in one widget; the Music-style mini-player slot | Same layout, Material bars |
| `GlassToolbar`, `GlassToolbarSpacer` | The floating bottom toolbar, merged capsules | Material buttons |
| `GlassKeyboardToolbar` | Items on the keyboard while a field has focus (`.keyboard` placement) | Full-width surface bar |
| `GlassTabBar`, `GlassTabBarItem`, `GlassMaterialTabBarStyle` | iOS 26's floating tab bar, draggable lens, `onSearch` tab | `NavigationBar`, floating or edge to edge |
| `GlassToggle` | iOS 26's switch, glass lens thumb | `Switch` |
| `GlassSlider` | Slider with a glass lens thumb, optional `divisions`, horizontal or vertical | `Slider` |
| `GlassRangeSlider` | Two-thumb range slider on the same track (SwiftUI has none) | `RangeSlider` |
| `GlassSegmentedControl`, `GlassSegment` | Segmented control, sliding lens | `SegmentedButton` |
| `GlassStepper` | Minus/plus capsule stepper | pair of icon buttons |
| `GlassPicker`, `GlassPickerItem` | Menu, inline, navigation-link or palette (segmented) picker | `DropdownButton` / `SegmentedButton` |
| `GlassWheelPicker` | `.pickerStyle(.wheel)`: scrolling rows under a clear-glass selection band, haptics | `ListWheelScrollView` on a Material surface |
| `GlassDatePicker` | Compact date picker opening a glass calendar | text button + `showDatePicker` |
| `GlassDateRangePicker` | A range of days: a capsule opening the range sheet, or the range calendar inline | text button + `showDateRangePicker` |
| `showGlassDatePicker`, `showGlassDateRangePicker`, `GlassCalendar` (`.range`) | The calendar sheet for one date or a range | `showDatePicker` / `showDateRangePicker` |
| `GlassMenuButton`, `GlassMenuItem` | Pull-down glass menu from an icon button | `MenuAnchor` |
| `GlassMenuController` | Drives a menu from an outer gesture: slide-to-select (`glideTo`) | open/close only |
| `GlassContextMenu` | Long-press lifts the child and opens the glass menu | popup menu |
| `GlassPopoverAnchor`, `showGlassPopover` | SwiftUI's iPhone popover: a glass bubble over its anchor | Material surface bubble |
| `showGlassAlert`, `GlassDialogAction` | iOS 26 alert: centred glass card, buttons side by side | `AlertDialog` |
| `showGlassConfirmationDialog` | Small glass card, actions stacked; cancel taken by a tap outside | `AlertDialog` |
| `showGlassActionSheet` | iOS 26's confirmation dialog on iPhone: stacked capsule buttons | modal bottom sheet |
| `showGlassSheet`, `GlassSheet`, `GlassSheetDetent` | Modal sheet with detents (`medium`, `large`, `fraction`, `height`) | modal bottom sheet |
| `showGlassFullScreenCover`, `GlassFullScreenCoverHandle` | `.fullScreenCover`: opaque edge-to-edge modal sliding up | full-screen `Dialog` |
| `showGlassToast`, `GlassToastAction`, `GlassToastHandle` | Glass capsule toast from the top, queued, swipe to dismiss | `SnackBar` |
| `GlassTextField` (`+ .password`) | Text field in a glass capsule; password with an eye button | `TextField` |
| `GlassTextEditor` | Scrolling multi-line editor in a glass rounded rect (SwiftUI `TextEditor`) | filled `TextField` |
| `GlassScrollIndicators` | UIKit-style scroll indicators (SwiftUI `.scrollIndicators`) | `Scrollbar` |
| `GlassSearchField` | Search capsule with magnifier and clear button | `SearchBar` |
| `GlassSearchable`, `GlassSearchController`, `GlassSearchSuggestion` | `.searchable`: field with a springing Cancel, suggestions listed in place of the content, scopes; bottom or navigation-bar placement | `SearchAnchor` |
| `GlassListSection`, `GlassListTile` | Inset-grouped list, like Settings; rows with leading/title/value/trailing | `Card` of `ListTile`s |
| `GlassSidebarList`, `GlassSidebarSection`, `GlassSidebarItem` | SwiftUI's `.listStyle(.sidebar)`: collapsible sections of icon rows with a selection; platters on iPhone, a rounded fill in an iPad split view's sidebar | `ListTile`s under expandable headers |
| `GlassPlainList`, `GlassPlainListSection` | SwiftUI's `.listStyle(.plain)`: full-width rows, inset hairlines, sticky headers | `ListTile`s with dividers and subheaders |
| `GlassDisclosureGroup` | SwiftUI's DisclosureGroup: a list row with a rotating chevron that expands its rows | `ExpansionTile` |
| `GlassEmptyState` (`+ .search`) | ContentUnavailableView: icon, title, description, actions | plain centred column |
| `GlassTipView`, `GlassPopoverTip`, `GlassTipController` | TipKit's `TipView` and `.popoverTip`: image, title, message, actions, close; shown once | Material 3 card |
| `GlassChip` | Capsule chip with selected state and delete button | `FilterChip` / `InputChip` |
| `GlassBadge` | Red count capsule (dot when empty) on a child's top trailing corner | `Badge` |
| `GlassActivityIndicator` | iOS's spinner on its own (`ProgressView()` with no value) | `CircularProgressIndicator` |
| `GlassPageControl` | Page dots on a glass capsule; tap and scrub | row of Material dots |
| `GlassProgressIndicator`, `GlassProgressStyle` | Linear bar on a glass track, or ring/spinner | `LinearProgressIndicator` / `CircularProgressIndicator` |
| `GlassGauge`, `GlassGaugeStyle` | SwiftUI's Gauge: linear capacity, accessoryCircular, accessoryCircularCapacity | `LinearProgressIndicator` / `CircularProgressIndicator` |
| `GlassSwipeActions`, `GlassSwipeAction` | List swipe actions: tinted capsules, full swipe, haptic | iOS layout, Material colour |
| `GlassPhotosPicker`, `pickGlassPhotos`, `GlassPickedPhoto` | SwiftUI's `PhotosPicker`: a glass trigger opening the system photo picker; items come back as local files | Material 3 button, Android Photo Picker |
| `GlassLabel` (`+ .text`) | SwiftUI's `Label`: icon and title, coloured like a vibrant label on glass | icon and text row, Material 3 sizes |
| `GlassLink`, `GlassShareLink` | SwiftUI's `Link` and `ShareLink`: glass triggers; your app opens the URL or share sheet | Material 3 button |
| `GlassColorPicker` | SwiftUI's `ColorPicker` row opening a glass sheet laid out as UIKit's: grid, spectrum and RGB/hex sliders, opacity, saved colours, eyedropper | `ListTile` and modal bottom sheet |
| `GlassRefresh`, `SliverGlassRefresh`, `GlassRefreshScrollPhysics` | `.refreshable`: pull to refresh around a scrollable, or as a sliver; UIScrollView's rubber band under the pull | `RefreshIndicator` |
| `GlassSymbol` | An SF Symbol drawn by iOS at run time (never bundled) | its `fallback` |

## Cookbook

One minimal example per component. All are in the example app's Gallery
(`example/lib/gallery.dart`) and `example/lib/components_demo.dart`
(`flutter run -t lib/components_demo.dart`).

### Glass button

```dart
const Text('Save').glassEffect(
  onPressed: save,
  padding: const EdgeInsetsDirectional.symmetric(horizontal: 24, vertical: 14),
)
```

`GlassButton` is SwiftUI's `.buttonStyle(.glass)` and `.glassProminent`,
with roles, control sizes, border shapes, and disabled and loading states:

```dart
GlassButton(onPressed: save, child: const Text('Save'))
GlassButton(
  onPressed: delete,
  role: GlassButtonRole.destructive,
  style: GlassButtonStyle.glassProminent,
  child: const Text('Delete'),
)
GlassButton.icon(onPressed: share, icon: CupertinoIcons.share, semanticLabel: 'Share')
GlassButton(onPressed: upload, loading: uploading, child: const Text('Upload'))
```

The system styles without glass are there too: `GlassButtonStyle.bordered`
(a grey fill, or the tint at low opacity, behind an accent label),
`.borderedProminent` (a solid accent fill), `.borderless` (accent text) and
`.plain` (label-coloured text). A destructive role turns them red, a null
`onPressed` greys them out, and they dim while pressed. On Android they are
`FilledButton.tonal`, `FilledButton` and `TextButton`. Their fills and press
dimming are estimated, not measured.

```dart
GlassButton(onPressed: edit, style: GlassButtonStyle.bordered, child: const Text('Edit'))
GlassButton(onPressed: more, style: GlassButtonStyle.borderless, child: const Text('Show more'))
```

Sizes are measured from SwiftUI on iOS 26.4 (iOS 26 draws mini as small and
extraLarge as large; icon-only buttons are capsules 12 pt wider than tall).
Set a default with `GlassControlSizeScope(size: GlassControlSize.small, ...)`.

`GlassFloatingActionButton` is the screen's primary action. iOS 26 has
none, so the glass path draws a large prominent glass circle, or a capsule
with `.extended`'s label. On Android it is Material 3's
`FloatingActionButton`. Put it in `GlassScaffold.floatingActionButton`
(see [Screen layout](#screen-layout)):

```dart
GlassFloatingActionButton(
  onPressed: compose,
  icon: CupertinoIcons.add,
  semanticLabel: 'New event',
)
GlassFloatingActionButton.extended(
  onPressed: compose,
  icon: CupertinoIcons.add,
  label: const Text('New event'),
)
```

`foregroundColor` sets the label and icon colour on both paths (a disabled
button keeps its dimmed look), and `cornerRadius` sets the radius of a
`GlassButtonShape.roundedRect` button.

### Card with padding

```dart
const LiquidGlass(
  shape: GlassShape.rect(24),
  padding: EdgeInsetsDirectional.all(20),
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Liquid Glass', style: TextStyle(fontSize: 22)),
      Text('Text on glass picks a readable colour.'),
    ],
  ),
)
```

Nested glass with `GlassShape.concentric()` follows the card's corners, inset
by the distance between them.

`minSize` makes the glass at least that size with the child centred, so a
36-pt circle around an 18-pt icon needs no padding arithmetic.

### Morphing pair with `glassId`

Give glass an identity and it morphs in and out of its neighbours as it
appears and disappears, like `glassEffectID`:

```dart
GlassGroup(
  spacing: 20,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      LiquidGlass(
        glassId: 'toggle',
        shape: const GlassShape.circle(),
        padding: const EdgeInsets.all(14),
        onPressed: () => setState(() => expanded = !expanded),
        child: Icon(expanded ? Icons.close : Icons.add),
      ),
      if (expanded)
        const Icon(Icons.favorite).glassEffect(
          glassId: 'extra',
          shape: const GlassShape.circle(),
          padding: const EdgeInsets.all(14),
        ),
    ],
  ),
)
```

### Merged union

Members with the same `unionId` are drawn as one shape however far apart
they are, like `glassEffectUnion`:

```dart
GlassGroup(
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 24,
    children: [
      for (final icon in [Icons.edit, Icons.share, Icons.delete])
        Icon(icon).glassEffect(
          shape: const GlassShape.circle(),
          unionId: 'tools',
          padding: const EdgeInsets.all(12),
        ),
    ],
  ),
)
```

### Clear glass over media

`Glass.clear` is the highly transparent variant for photos and video:

```dart
Stack(
  alignment: Alignment.center,
  children: [
    Image.asset('cover.jpg'),
    const Icon(Icons.play_arrow, size: 36).glassEffect(
      glass: Glass.clear.interactive(),
      shape: const GlassShape.circle(),
      padding: const EdgeInsets.all(16),
    ),
  ],
)
```

### Tinted glass

```dart
LiquidGlass(
  glass: Glass.regular.tint(Colors.blue),
  onPressed: () {},
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
  child: const Text('Tinted'),
)
```

`Glass.regular.materialSurface(color)` colours only the Android (Material)
surface, for tinted chrome there while iOS keeps its glass.
`GlassSurface.colorOf(context, glass: ..., backdrop: ...)` returns the
opaque colour a glass resolves to, for contrast checks on labels drawn
over it (exact on Material, an estimate over `backdrop` on glass).

`GlassScrollEdge` is the bars' scroll edge effect on its own: a blurred
fade at the `top` or `bottom` (`edge: GlassScrollEdgePosition.bottom`) in
`color` (the page background by default), for custom bars.

### Tab bar

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/tab-bar.png" width="240" alt="tab bar" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/tab-bar-photo.png" width="240" alt="tab bar photo" />
</p>

iOS 26's floating tab bar. Pressing turns the selected pill into a clear
glass lens that magnifies the tabs under it; dragging slides it between
tabs; letting go springs it to the nearest tab and calls `onSelected`.

On iOS 26, `mode: GlassRenderMode.native` can use the complete system
control for two to four SF Symbol, Cupertino or Material icon tabs at the
normal bottom position. UIKit owns the vibrant labels and interactive lens
together. Bundled Flutter icons become cached template images, preserving
their normal and selected artwork without encoding images during a drag.
Cached templates refresh when fonts finish loading or change. Empty-string
badges use the system's 18-point dot, including on bitmap icon tabs.
This requires Flutter's synchronous platform-view gesture policy (tested
with Flutter 3.47.7); older Flutter SDKs keep the existing renderer without
raising the package's minimum SDK. Custom layouts, materials, search,
minimizing and Reduce Motion also keep that renderer.

```dart
Stack(
  children: [
    pages[tab],
    Positioned(
      left: 21,
      right: 21,
      bottom: 21,
      child: Center(
        child: GlassTabBar(
          items: const [
            GlassTabBarItem(icon: CupertinoIcons.clock_fill, label: 'History'),
            GlassTabBarItem(
              icon: CupertinoIcons.text_quote,
              label: 'Snippets',
              badge: '3', // '' shows a dot
            ),
            GlassTabBarItem(icon: CupertinoIcons.gear_solid, label: 'Settings'),
          ],
          selectedIndex: tab,
          onSelected: (i) => setState(() => tab = i),
        ),
      ),
    ),
  ],
)
```

Tabs sit `itemWidth` (86.0, as on iOS) apart and move closer evenly when
the bar would not fit, so five tabs fit a phone. Press, drag and release
follow iOS 26's measured springs: the lens trails the finger and wobbles with
its acceleration. The lens is drawn with the package's shader, fitted to iOS
26.4's tab lens: unfrosted, it refracts what lies just outside its edge into
a band and splits colour there. So that the lens can refract the bar, the bar
is shader glass too whenever the shader is available (pass `mode:` to force
another path). Give a tab an `activeIcon` for its selected
state. The selected tab takes `tint` (default: iOS 26's tab bar
blue, measured from SwiftUI's `TabView`); the others take glass's readable
colour. `onSearch` adds iOS 26's search tab, a glass circle beside the bar.
On Android it is a Material 3 `NavigationBar` in the same floating capsule;
`materialStyle: GlassMaterialTabBarStyle.edgeToEdge` draws Material 3's
full-width bar instead, safe area inside, with `onSearch` as a last
destination (`GlassScaffold` pads the body to match).
Each tab is a selectable button for VoiceOver and TalkBack, the order follows
the reading direction, and with Reduce Motion the pill moves without
animating.

To shrink the bar to its selected tab as the page scrolls down (SwiftUI's
`.tabBarMinimizeBehavior(.onScrollDown)`), pass
`minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown` to a bar inside
a `GlassScaffold`. It expands again near the top of the page or when the
circle is tapped. With a bottom accessory, the accessory slides into the
bar's row beside the circle.

For SwiftUI's `.tabViewStyle(.sidebarAdaptable)`, pass
`style: GlassTabBarStyle.sidebarAdaptable`. On a regular width (an iPad,
700 pt and up) a `GlassScaffold` floats the tabs as text at the top with a
sidebar button; the sidebar lists the tabs with their icons. Phones keep
the bottom bar.

For the exact icons iOS draws, use `GlassTabBarItem.symbol` with an SF
Symbol name. iOS renders the symbol at run time (nothing is bundled), at
`TabView`'s size and position; other platforms show `fallback`.

```dart
GlassTabBarItem.symbol(
  'house.fill',
  fallback: CupertinoIcons.house_fill,
  label: 'Home',
),
```

For SVG or image icons, use `GlassTabBarItem.custom`. The bar draws the
widget inside an `IconTheme` with its icon size and colour, so widgets that
read it (`ImageIcon`, a theme-tinted SVG) follow the selection; plain images
keep their own colours.

```dart
const GlassTabBarItem.custom(
  iconWidget: ImageIcon(AssetImage('assets/home.png')),
  activeIconWidget: ImageIcon(AssetImage('assets/home_fill.png')),
  label: 'Home',
)
```

`GlassTabBarItem.icon` is null for custom items.

`labelMaxTextScale` caps how far the labels follow the system text size
(the glass bar keeps iOS's default size; Material's `NavigationBar` stops
at 1.3 on its own).

### Navigation bar

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/navigation-bar.png" width="240" alt="navigation bar" />
</p>

```dart
// Inline title
Scaffold(
  extendBodyBehindAppBar: true,
  appBar: GlassNavigationBar(
    title: const Text('Inbox'),
    scrollEdgeStyle: GlassScrollEdgeStyle.progressive, // optional
    actions: [GlassButton.icon(
      onPressed: share, icon: CupertinoIcons.share, semanticLabel: 'Share')],
  ),
  body: ...,
)

// Large title
CustomScrollView(slivers: [
  SliverGlassNavigationBar(largeTitle: const Text('Inbox'), actions: [...]),
  SliverList(...),
])
```

No bar background, as on iOS 26: a `GlassBackButton` when the route can
pop (a `leading` icon button is a 44-pt circle, as SwiftUI's), the actions
merged into one glass capsule (a lone action is a 44-pt circle), and a fade at the top once
content is under the bar. `GlassScrollEdgeStyle.progressive` is an opt-in
graduated blur under the bar (strongest at the top, easing to sharp further
down); the default `uniform` is one even blur. The large title scrolls away
with the content, the inline title fades in once it has gone, and pulling
down stretches the large title. Metrics are measured from SwiftUI's
`NavigationStack` (`tool/reference/`). On Android these are `AppBar` and
`SliverAppBar.large`.

Split the actions into separate pills as SwiftUI's `ToolbarItemGroup` and
`ToolbarSpacer` do: a `GlassToolbarSpacer` in `actions` starts a new capsule
12 pt away. A `GlassBarItem(sharedBackground: false)` stands apart with no
capsule, as `.sharedBackgroundVisibility(.hidden)` (give it a non-glass
child, such as a plain button or an avatar). Both paths, native and shader.

```dart
GlassNavigationBar(
  title: const Text('Inbox'),
  actions: [
    GlassButton.icon(onPressed: compose, icon: CupertinoIcons.square_pencil, semanticLabel: 'Compose'),
    GlassButton.icon(onPressed: more, icon: CupertinoIcons.ellipsis, semanticLabel: 'More'),
    const GlassToolbarSpacer(),
    GlassButton.icon(onPressed: share, icon: CupertinoIcons.share, semanticLabel: 'Share'),
    const GlassToolbarSpacer(),
    GlassBarItem(
      sharedBackground: false,
      child: GlassButton.icon(onPressed: profile, icon: CupertinoIcons.person_crop_circle_fill,
          semanticLabel: 'Profile', style: GlassButtonStyle.plain),
    ),
  ],
)
```

A list in `SliverFillRemaining` takes every drag, so the large title never
collapses. When the body scrolls itself (a `ListView`, a paged list), use
`GlassLargeTitleScrollView`: scrolling the body collapses the title first.

```dart
GlassLargeTitleScrollView(
  navigationBar: const SliverGlassNavigationBar(largeTitle: Text('Inbox')),
  body: ListView.builder(itemCount: mails.length, itemBuilder: buildRow),
)
```

The body sits below the bar, not under it. Content that can be slivers
belongs in a `CustomScrollView` after the bar, so it scrolls under the glass.

`materialBuilder` replaces the Android bar: it receives the default
`AppBar` (which already follows your `AppBarTheme`) and returns any
`PreferredSizeWidget`, whose `preferredSize` sizes the `Scaffold` slot.
`SliverGlassNavigationBar.materialBuilder` does the same for the sliver
bar: it receives the default `SliverAppBar.large` and returns a sliver.

### Screen layout

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/bottom-accessory.png" width="240" alt="bottom accessory" />
</p>

```dart
GlassScaffold(
  navigationBar: const GlassNavigationBar(title: Text('Inbox')),
  tabBar: GlassTabBar(items: tabs, selectedIndex: tab, onSelected: pick),
  bottomAccessory: GlassBottomAccessory(child: nowPlaying), // optional
  floatingActionButton: GlassFloatingActionButton( // optional
    onPressed: compose,
    icon: CupertinoIcons.add,
    semanticLabel: 'Compose',
  ),
  body: ListView(children: rows),
)
```

One widget lays out an iOS 26 screen. The body runs under the bars. The
tab bar floats 21 pt above the home indicator, and an optional accessory
floats above it, like Music's mini-player. The body's `MediaQuery`
padding grows by the bars, so scroll views keep their content clear of
them. Read that padding inside the body, not with a context from above
the scaffold. The body is a `GlassBackdropSource` unless
`sampleBackdrop: false`.

A `floatingActionButton` floats at the end, 16 above the bottom bars (or
the safe area); it does not pad the body. While the keyboard is open the
tab bar, toolbar, accessory and floating button step aside, as on iOS,
instead of riding up onto it; they stay while focus is inside them. Pass
`hideBottomBarsWithKeyboard: false` to keep them above the keyboard.

### Toolbar

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/toolbar.png" width="240" alt="toolbar" />
</p>

```dart
GlassScaffold(
  toolbar: GlassToolbar(children: [
    GlassButton.icon(onPressed: reply, icon: CupertinoIcons.reply,
        semanticLabel: 'Reply'),
    const GlassToolbarSpacer(),
    GlassButton.icon(onPressed: compose, icon: CupertinoIcons.pencil,
        semanticLabel: 'Compose'),
  ]),
  body: ...,
)
```

Neighbouring items merge into one glass capsule. A `GlassToolbarSpacer`
starts a new capsule and pushes the groups apart, like SwiftUI's
`ToolbarSpacer`.

`GlassKeyboardToolbar` is SwiftUI's `ToolbarItemGroup(placement: .keyboard)`:
its items rest on the keyboard while a field inside `child` has focus.

```dart
GlassKeyboardToolbar(
  children: [
    GlassButton.icon(onPressed: () => FocusManager.instance.primaryFocus
        ?.previousFocus(), icon: CupertinoIcons.chevron_up,
        semanticLabel: 'Previous field'),
    const GlassToolbarSpacer(),
    GlassButton(onPressed: () => FocusManager.instance.primaryFocus
        ?.unfocus(), child: const Text('Done')),
  ],
  child: Column(children: [GlassTextField(...), GlassTextField(...)]),
)
```

### Toggle, slider, segmented control, stepper

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/controls.png" width="240" alt="controls" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/stepper.png" width="240" alt="stepper" />
</p>

```dart
GlassToggle(value: wifi, onChanged: (v) => setState(() => wifi = v))
GlassSlider(value: volume, onChanged: (v) => setState(() => volume = v))
GlassSlider(axis: Axis.vertical, value: level, onChanged: (v) => setState(() => level = v))
GlassRangeSlider(values: price, onChanged: (v) => setState(() => price = v))
GlassSegmentedControl<Period>(
  segments: const [
    GlassSegment(value: Period.day, label: Text('Day')),
    GlassSegment(value: Period.week, label: Text('Week')),
  ],
  selected: period,
  onChanged: (p) => setState(() => period = p),
)
GlassStepper(value: count, min: 0, max: 10, onChanged: (v) => setState(() => count = v))
```

As in iOS 26, each thumb turns into a clear glass lens while it is
pressed or dragged. The segmented control's lens slides between segments
with a haptic on each one.
`axis: Axis.vertical` stands a slider up with its minimum at the bottom,
as a rotated SwiftUI `Slider` (give it a height). `GlassRangeSlider` has
no SwiftUI counterpart; it follows the single slider's geometry with two
thumbs that never cross. A touch takes the nearest thumb, and on
overlapping thumbs the drag's direction picks; each thumb is its own
slider for VoiceOver. On Android it is a `RangeSlider`. All four follow the reading direction and
Reduce Motion. On Android they are `Switch`, `Slider`, `SegmentedButton`
and a pair of icon buttons.

### Text editor and scroll indicators

```dart
SizedBox(
  height: 240,
  child: GlassTextEditor(controller: notes, placeholder: 'Notes'),
)

GlassScrollIndicators(
  visibility: GlassScrollIndicatorVisibility.hidden,
  child: ListView(children: rows),
)
```

`GlassTextEditor` is SwiftUI's `TextEditor` in a glass rounded rect: it
fills its parent's height (200 pt when unbounded, or `height`), scrolls its
text with UIKit-style indicators, and keeps the caret above the keyboard
when the keyboard covers part of it. Android draws a filled Material
`TextField` that expands to the same height. `GlassScrollIndicators` gives
any scrollable SwiftUI's `.scrollIndicators(.automatic / .visible / .hidden
/ .never)`; `.hidden` also turns off Flutter's desktop scrollbar.

### Text field and search field

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/text-field.png" width="240" alt="text field" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/search-field.png" width="240" alt="search field" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/search-tab.png" width="240" alt="search tab" />
</p>

```dart
GlassTextField(
  placeholder: 'Email',
  clearButton: true,
  onChanged: (text) => setState(() => email = text),
)

const GlassTextField.password(
  placeholder: 'Password',
  onSubmitted: logIn,
)

GlassSearchField(onChanged: (q) => setState(() => query = q))
```

The text field is a glass capsule (a rounded rect when multi-line) with an
optional `prefix` and `suffix`, a clear button, an `errorText` under the
field, and a `semanticLabel` for screen readers. `.password` obscures the
text and adds an eye button that shows and hides it. Put the search field
in a `GlassBottomAccessory` slot or a toolbar for iOS 26's bottom search.
On Android they are Material 3's `TextField` and `SearchBar` (styled by
`InputDecorationTheme` / `SearchBarTheme`); `materialBuilder` wraps or
replaces that widget, as `GlassNavigationBar`'s does.

Geometry: `contentPadding` replaces the measured insets (single- and
multi-line) and `minHeight` the 48-pt height (`TextFieldMetrics`), so a
52-pt composer with 44-pt buttons or a 38-pt form row is reachable.
`textDirection`, `textAlign` and `style` reach the text only; the capsule
follows the app's `Directionality`.

```dart
GlassTextField(
  minHeight: 52,
  contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 4),
  textDirection: TextDirection.ltr, // e.g. a code field in an RTL app
  suffix: sendButton, // 44 x 44
)
```

For SwiftUI's `.searchable` presentation wrap the screen's content (a
`GlassScaffold` body) in `GlassSearchable`: tapping the field springs a
close button out of its end, `suggestionsBuilder` rows replace the
content as a plain list (as SwiftUI's do) and `scopes` become a
`GlassSegmentedControl` at the top once a query is typed (under the
field in the navigation-bar placement). `placement` picks iPhone's floating bottom field or the
navigation-bar one; a `GlassSearchController` reads or drives the text,
activation and scope. On Android it is Material 3's `SearchAnchor`; scopes
show there only while search is active too (in the open search view, then
under the bar while a query remains).

```dart
GlassSearchable(
  controller: search,
  scopes: const ['All', 'Recent'],
  suggestionsBuilder: (context, search) => [
    for (final hit in hits(search.text))
      GlassSearchSuggestion(title: Text(hit), onSelected: () => open(hit)),
  ],
  child: const MailList(),
)
```

### List section

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/list-section.png" width="240" alt="list section" />
</p>

```dart
GlassListSection(
  header: const Text('General'),
  children: [
    GlassListTile(
      leading: const Icon(CupertinoIcons.wifi),
      title: const Text('Wi-Fi'),
      trailing: GlassToggle(value: wifi, onChanged: setWifi),
    ),
    GlassListTile(
      title: const Text('About'),
      value: 'iOS 26.4',
      chevron: true,
      onTap: openAbout,
    ),
  ],
)
```

iOS 26's inset-grouped list, measured against SwiftUI on iOS 26.4: rows on
a rounded platter with hairline separators and optional header and footer.
The platter is opaque by default, as iOS 26 Settings; pass
`glass: Glass.regular` for a Liquid Glass platter over imagery. A tile's
row highlights while pressed. On Android it is a Material 3 filled `Card`
of `ListTile`s.

`backgroundColor` and `separatorColor` replace the iOS system platter and
hairline colours (the background is ignored when `glass` is set).

### Sidebar list

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/sidebar-list.png" width="240" alt="sidebar list" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/split-view.png" width="240" alt="split view" />
</p>

```dart
GlassSplitView(
  sidebar: GlassSidebarList<String>(
    selection: selection,
    onSelectionChanged: (v) => setState(() => selection = v),
    sections: const [
      GlassSidebarSection(
        header: Text('Library'),
        items: [
          GlassSidebarItem(
            value: 'Inbox',
            title: Text('Inbox'),
            icon: Icon(CupertinoIcons.tray),
            badge: '12',
          ),
          GlassSidebarItem(value: 'Sent', title: Text('Sent')),
        ],
      ),
    ],
  ),
  detail: MailboxPage(selection),
)
```

SwiftUI's `List { Section(isExpanded:) … }.listStyle(.sidebar)`,
measured on iOS 26.4. Each header carries a disclosure chevron and
collapses its rows with a spring (at once under Reduce Motion); pass
`isExpanded` and `onExpansionChanged` to control it. On iPhone the rows
sit on inset-grouped platters under 17-pt semibold headers, the selected
row filled; in a side-by-side `GlassSplitView` sidebar the rows sit on
the column's glass with a rounded selection, and at compact width a
selection pushes the split view's next column. `layout` forces either
form. On Android: `ListTile`s under expandable headers.

### Plain list

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/plain-list.png" width="240" alt="plain list" />
</p>

```dart
GlassPlainList(
  sections: [
    GlassPlainListSection(
      header: const Text('Mailboxes'),
      children: [
        for (final box in boxes)
          GlassSwipeActions(
            key: ValueKey(box),
            trailing: [
              GlassSwipeAction(
                icon: CupertinoIcons.trash,
                label: 'Delete',
                destructive: true,
                onPressed: () => delete(box),
              ),
            ],
            child: GlassListTile(title: Text(box), onTap: () => open(box)),
          ),
      ],
    ),
  ],
)
```

SwiftUI's `List` with `.listStyle(.plain)`, like Mail's mailbox list:
full-width rows on the page background with a hairline under every row
(16 pt in, or under the title after a leading icon; 16 pt short of the
end), and section headers that stick to the top while their section
scrolls under them (`stickyHeaders: false` turns that off). Swipe rows
work as in any list. `GlassPlainListSection` is a sliver, so it also fits
a `CustomScrollView` of your own. Measured against SwiftUI on iOS 26.4,
light and dark. On Android it is `ListTile`s with dividers and Material
subheaders.

### Disclosure group

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/disclosure-group.png" width="240" alt="disclosure group" />
</p>

```dart
GlassListSection(
  header: const Text('Settings'),
  children: [
    GlassDisclosureGroup(
      leading: const Icon(CupertinoIcons.gear),
      label: const Text('Advanced'),
      initiallyExpanded: true,
      children: const [
        GlassListTile(title: Text('Proxy'), value: 'Off'),
        GlassListTile(title: Text('DNS'), value: 'Automatic'),
      ],
    ),
  ],
)
```

A list row that expands to reveal more rows beneath it, like SwiftUI's
`DisclosureGroup`: the label row lays out as a list row whose chevron
rotates to point down while the children, indented, spring open, and it
keeps the list's press highlight. Leave the state internal with
`initiallyExpanded`, or drive it with `isExpanded` and
`onExpansionChanged`. Geometry measured against SwiftUI on iOS 26.4. On
Android it is a Material 3 `ExpansionTile`.

### Chip and badge

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/badge.png" width="240" alt="badge" />
</p>

```dart
GlassChip(
  label: 'Whale watching',
  icon: CupertinoIcons.tag,
  selected: picked,
  onSelected: (v) => setState(() => picked = v),
  onDeleted: () => remove('Whale watching'),
)

GlassBadge.count(count: unread, child: const Icon(CupertinoIcons.mail))
```

The chip is a glass capsule with a selected state (tinted glass) and an
optional delete button; without `onSelected` it is a display-only tag. The
badge is iOS's small solid red capsule with a count (a dot when empty,
hidden at 0) on a child's top trailing corner — iOS draws badges solid,
not glass. Geometry estimated, not yet measured. On Android: `FilterChip`
/ `InputChip` and `Badge`.

`GlassChip.subtitle` shows a secondary text after the label, such as a
count, and is read with it.

### Page control and progress

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/page-control.png" width="240" alt="page control" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/progress.png" width="240" alt="progress" />
</p>

```dart
GlassPageControl(
  count: 3,
  controller: pageController,
  onPageChanged: (page) => debugPrint('page $page'),
)

GlassProgressIndicator(value: downloaded)   // 0..1, null indeterminate
const GlassProgressIndicator.circular()     // a spinner
```

Tapping a half of the page control steps a page and dragging scrubs the
dots, like UIKit's interactive page control. The progress indicator is a
linear bar on a glass track, or a circular ring (iOS's activity spinner
while indeterminate); the fill defaults to system blue. Geometry
estimated, not yet measured. On Android: a row of Material dots, and
Material 3 progress indicators.

### Page view

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/page-view.png" width="240" alt="page view" />
</p>

```dart
GlassPageView(
  onPageChanged: (page) => debugPrint('page $page'),
  children: const [Welcome(), Features(), GetStarted()],
)
```

SwiftUI's `TabView` with `.tabViewStyle(.page)`: pages swiped sideways
over a `GlassPageControl` that follows them, centred above the bottom safe
area. Tapping or scrubbing the dots moves the pages. `indexDisplayMode`
is `automatic` (dots with two or more pages), `always` or `never`;
`GlassPageView.builder` builds pages on demand, and a `controller` reads
or drives the page. Pages follow the reading direction. The dots' 12-pt
lift is estimated. On Android: Material dots.

### Empty state

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/empty-state.png" width="240" alt="empty state" />
</p>

```dart
GlassEmptyState(
  icon: const Icon(CupertinoIcons.tray),
  title: const Text('No Mail'),
  description: const Text('New messages you receive will appear here.'),
  actions: [GlassButton(onPressed: refresh, child: const Text('Refresh'))],
)

GlassEmptyState.search(query: 'kiwi')
```

SwiftUI's `ContentUnavailableView`: a centred icon, title, description and
stacked actions where a list or a search has nothing to show. `.search`
draws the magnifying glass, "No Results for “kiwi”" and a hint, so an
empty search is one line (`searchTitle` and `searchDescription` are exposed
to localise them). Actions are small buttons unless a
`GlassControlSizeScope` above says otherwise. It draws no platter of its
own and nothing animates. Geometry measured against SwiftUI on iOS 26.4.
On Android the same column takes Material 3 typography.

### Tips

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/tips.png" width="240" alt="tips" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/popover-tip.png" width="240" alt="popover tip" />
</p>

```dart
final favoriteTip = GlassTipController(
  dismissed: prefs.getBool('favoriteTip') ?? false,
  onDismissed: (_) => prefs.setBool('favoriteTip', true),
);

GlassTipView(tip: const GlassTip(title: Text('Save as a Favorite')),
    controller: favoriteTip)

GlassPopoverTip(tip: filterTip, controller: filterTipController,
    child: filterButton)
```

TipKit's inline `TipView` and `.popoverTip`: an opaque platter (or a
bubble with an arrow, above the anchor or below when there is no room)
with an image, title, message, actions and a close button. A tip shows
until its controller is dismissed (close, a tap outside a popover, or
your action); the package stores nothing, so persist through
`onDismissed` and hydrate with `dismissed:`. `reset()` shows it again.
There is no rules or events engine. Mirrors under RTL; Reduce Motion
drops the scale and collapse animations. On Android: a Material 3 card.

### Gauge

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/gauge.png" width="240" alt="gauge" />
</p>

```dart
GlassGauge(
  value: 0.62,
  label: const Text('Battery'),
  currentValueLabel: const Text('62%'),
  minimumValueLabel: const Text('0'),
  maximumValueLabel: const Text('100'),
)
GlassGauge(
  value: 21, min: 0, max: 40,
  style: GlassGaugeStyle.accessoryCircular,
  label: const Text('Temp'),
  currentValueLabel: const Text('21'),
  tint: GlassSystemColors.orange,
)
```

SwiftUI's `Gauge` in its three forms: `linearCapacity` (the default, a
capsule track filled to the value), `accessoryCircular` (an open ring with
a dot marking the value) and `accessoryCircularCapacity` (a ring filled to
the value). `tint` colours the fill (by default blue on the linear gauge
and the label colour on the rings, as SwiftUI), and the value does not
animate; SwiftUI's gauges do not either. Geometry measured against SwiftUI
on iOS 26.4. On Android it is a
Material 3 `LinearProgressIndicator` or `CircularProgressIndicator` with
the labels around it.

### Inspector

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/inspector.png" width="240" alt="inspector" />
</p>

```dart
GlassInspector(
  isPresented: showDetails,
  onPresentedChanged: (shown) => setState(() => showDetails = shown),
  inspector: (context) => const DetailsForm(),
  child: const NotesList(),
)
```

SwiftUI's `.inspector(isPresented:)`. At regular width (700 pt and up) it
is a trailing column, 320 pt wide, that slides in beside the content
(on the left in right-to-left text). At compact width it is a glass
sheet at the large detent, as iOS 26 opens it; pass `detents` for others.
Swiping or tapping the sheet away calls `onPresentedChanged(false)`, and
an open inspector moves between sheet and column when the window
resizes. The column width and timing are estimated. On Android: a
Material 3 surface column, or a modal bottom sheet.

### Safe-area bar

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/safe-area-bar.png" width="240" alt="safe area bar" />
</p>

```dart
GlassSafeAreaBar(
  edge: GlassSafeAreaEdge.bottom,
  bar: GlassButton(onPressed: compose, child: const Text('Compose')),
  child: ListView(children: rows),
)
```

SwiftUI's `.safeAreaBar(edge:)`: a bar on any edge (`top`, `bottom`,
`start`, `end`) that sits inside the safe area and grows the content's
safe-area padding by its size, so scroll views start clear of it and
scroll under it. `alignment` places it along the edge and `spacing`
adds a gap. Top and bottom bars get iOS 26's scroll edge effect once
content is beneath them. The bar paints only what it is given, so give it
glass. Placement measured on iOS 26.4 (bar at the safe edge, inset equal
to its height).

### Bottom action bar

```dart
GlassBottomActionBar(
  leading: const Text('Total  \$42'),
  actions: [
    GlassButton(
      style: GlassButtonStyle.glassProminent,
      onPressed: checkout,
      child: const Text('Checkout'),
    ),
  ],
  child: ListView(children: rows),
)
```

The page's main actions pinned above the home indicator while the content
scrolls under them, built on `GlassSafeAreaBar` (same inset and scroll
edge effect). Actions share the width after `leading` equally, 16 pt in
from the sides; glass buttons in the bar default to `GlassControlSize.large`
(`size` changes it). The vertical insets are a design default, not yet
measured against SwiftUI.

### Sheet

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/sheet.png" width="240" alt="sheet" />
</p>

```dart
showGlassSheet<void>(
  context: context,
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  builder: (context) => details,
);
```

The sheet works like SwiftUI's `presentationDetents`:
- It follows a drag between its detents, and a drag or fling below the
  lowest one dismisses it.
- At a partial detent it is floating glass, 8 pt in from the screen's
  sides at any height (measured from SwiftUI up to `.height(765)`).
- At `large` (or a detent within ~31 pt of it) it runs edge to edge, opaque, with the screen's own corners.
- `GlassSheetDetent.fraction(0.6)` and `.height(400)` make custom detents.
- `cornerRadius` and `grabberSize` change the floating sheet's corners and
  grabber (iOS 26's 38 and 34.67 x 5 by default). On Android
  `cornerRadius` rounds the bottom sheet's top corners.
- `maxHeightFactor` caps the whole sheet, grabber and inset included, at a
  fraction of the screen. `enableDrag: false` turns dragging off while
  `isDismissible` still governs a tap outside. `isScrollControlled`
  overrides the Material sheet's own choice.
- A glass sheet samples the page: below `large` the page shows, blurred,
  through its content. `contentSurface: color` makes it opaque in that
  colour at every detent (the bottom sheet's background on Android).

### Full-screen cover

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/full-screen-cover.png" width="240" alt="full screen cover" />
</p>

```dart
final cover = showGlassFullScreenCover<void>(
  context: context,
  builder: (context) => Column(
    children: [
      Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
          child: GlassButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ),
      ),
      const Expanded(child: PlayerView()),
    ],
  ),
);
// later: cover.dismiss();
```

SwiftUI's `.fullScreenCover`: an opaque page sliding up over the whole
screen, for a video player or a photo editor. The page below neither
scales nor dims; the background runs edge to edge while the content
respects the safe area, and with Reduce Motion it cross-fades instead of
sliding. `Navigator.pop` from inside closes it, or keep the returned
`GlassFullScreenCoverHandle` (`dismiss`, and `result` completes with the
value it closed with) to close it from anywhere. Layout matches SwiftUI,
and the slide's timing is fitted from a recording of SwiftUI's cover. On
Android it is a Material 3 full-screen dialog.

Two options SwiftUI's cover lacks, both off by default:
`dragToDismiss: true` enables an app-defined downward dismissal gesture, and
`showsCloseButton: true` adds a glass xmark close button top-trailing (a
Material close icon on Android).

Cover drag has its own policy, independent of sheets. Defaults preserve
the existing quarter-height or 700 logical-pixels/second release behavior.
Use `dragConfiguration` to choose distance, fling speed, upward resistance
and return spring; `flingVelocity: double.infinity` requires distance alone.
Cancelled or refused drags return to rest, and child scrollables keep their
own gestures. Reduce Motion snaps the return into place.

```dart
showGlassFullScreenCover<void>(
  context: context,
  builder: (context) => PlayerView(),
  dragToDismiss: true,
  dragConfiguration: const GlassFullScreenCoverDragConfiguration(
    dismissFraction: 0.35,
    flingVelocity: 1000,
  ),
);
```

### Menu button and controller

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/control-group.png" width="240" alt="control group" />
</p>

```dart
GlassMenuButton(
  items: [
    GlassMenuItem(label: 'Copy', icon: CupertinoIcons.doc_on_doc,
        onSelected: copy),
    GlassMenuItem(label: 'Delete', icon: CupertinoIcons.trash,
        destructive: true, onSelected: delete),
  ],
)
```

Without `icon` and `semanticLabel` it is the ellipsis "More" button. The
menu opens over the button, from its top corner, as SwiftUI's `Menu`
does; measured from SwiftUI. `GlassMenuController` drives it from an outer
gesture — iOS's slide-to-select under a long-press:

```dart
final controller = GlassMenuController();

GestureDetector(
  onLongPressStart: (_) => controller.open(),
  onLongPressMoveUpdate: (details) =>
      controller.glideTo(details.globalPosition),
  onLongPressEnd: (_) => controller.endGlide(),
  onLongPressCancel: controller.cancelGlide,
  child: const Text('Hold, then slide'),
)

GlassMenuButton(controller: controller, /* ... */)
```

On Android it is a Material 3 `MenuAnchor`; gliding is a no-op there, but
opening and closing still work. `materialStyle` styles its `IconButton`;
`GlassMenuButton.compactMaterialStyle` fits a 32-pt host.

`GlassMenuItem.color` tints a row's label and icon on both paths; disabled
and `destructive` rows keep their own colours.

#### Sections, submenus and a primary action

```dart
GlassMenuButton(
  primaryAction: newDocument, // a tap runs it; a long-press opens the menu
  items: [
    GlassMenuItem.section(title: 'Edit', items: [
      GlassMenuItem(label: 'Copy', icon: CupertinoIcons.doc_on_doc,
          onSelected: copy),
    ]),
    GlassMenuItem.submenu(
      label: 'Sort By',
      icon: CupertinoIcons.arrow_up_arrow_down,
      items: [
        GlassMenuItem(label: 'Name', onSelected: byName),
        GlassMenuItem(label: 'Date', onSelected: byDate),
      ],
    ),
  ],
)
```

As SwiftUI's `Section`, `Menu` and `Menu(primaryAction:)`. Sections have
dividers between them and an optional title; rows between sections form
one of their own. A submenu row has a chevron. Tapping it makes the menu
recede and shows the submenu over it, as iOS 26 does; its own row or the
receded menu goes back. Both work in `GlassContextMenu` too. On Material,
sections get dividers and a title label, and a submenu is a
`SubmenuButton`. In the context menu's popup, a submenu's rows show under
its title.

### Context menu

```dart
GlassContextMenu(
  items: [GlassMenuItem(label: 'Copy', icon: CupertinoIcons.doc_on_doc,
      onSelected: copy)],
  child: photo,
)
```

A long-press lifts the item over the blurred page and opens the glass menu
beside it. Its items take sections and submenus as the menu button's do.
Assistive tech gets every action as a custom action, with submenus opened up. On Android the
long-press opens a Material popup menu.

### Popover and picker

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/popover.png" width="240" alt="popover" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/picker.png" width="240" alt="picker" />
</p>

```dart
GlassPopoverAnchor(
  popoverBuilder: (_) => const Padding(
    padding: EdgeInsets.all(16),
    child: Text('Liquid Glass popover'),
  ),
  builder: (context, open) => GlassButton.icon(
    onPressed: open, icon: CupertinoIcons.info, semanticLabel: 'Info'),
)

GlassPicker<Period>(
  items: const [
    GlassPickerItem(value: Period.day, label: 'Day'),
    GlassPickerItem(value: Period.week, label: 'Week'),
  ],
  selected: period,
  onChanged: (p) => setState(() => period = p),
)
```

- **Popover:** the glass bubble opens over its button, and the button steps
  aside while it's open, as in SwiftUI. `showGlassPopover` anchors one to
  any widget.
- **Picker:** SwiftUI's menu style. It opens the glass menu with the
  current choice checked.
- **Palette picker:** `style: GlassPickerStyle.palette` lays the choices
  side by side with the current one on a thumb. On iOS 26 SwiftUI draws
  `.pickerStyle(.palette)` outside a `Menu` as its segmented control, so
  this is `GlassSegmentedControl`; an item's `icon` replaces its label
  (which VoiceOver still reads). On Android it is a `SegmentedButton`.

### Date picker

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/date-picker.png" width="240" alt="date picker" />
</p>

```dart
GlassDatePicker(
  value: date,
  firstDate: DateTime(2020),
  lastDate: DateTime(2030),
  onChanged: (d) => setState(() => date = d),
)
```

The compact style: the date in a grey capsule, opening a glass calendar
popover. Picking a day closes it. On Android, a text button opening
Material's `showDatePicker`.

`showGlassDatePicker(context: context, initialDate: ..., firstDate: ...,
lastDate: ...)` returns a `Future<DateTime?>`: a glass sheet with the
calendar (picking a day confirms) or the wheels (a checkmark confirms);
dismissing returns null. On Android it is `showDatePicker`.
`firstDayOfWeek` (0 = Sunday to 6 = Saturday) overrides the locale's week
start on the calendar; on Android the locale decides.

`showGlassDateRangePicker(context: context, initialRange: ..., firstDate:
..., lastDate: ...)` returns a `Future<DateTimeRange?>` from the same
sheet: the first tap picks the start, the second the end (a tap before the
start begins again), drawn as iOS does with blue end circles and a lighter
band between; the checkmark confirms once both ends are picked. On
Android it is `showDateRangePicker`. `GlassCalendar.range` is the
calendar on its own.

`GlassDateRangePicker(value: trip, firstDate: ..., lastDate: ...,
onChanged: ...)` keeps a range inline: by default a capsule reading
"Oct 6 – Oct 9, 2026" that opens the same sheet, or with
`style: GlassDatePickerStyle.graphical` the range calendar itself.
`onChanged` receives only complete ranges. On Android both are a button
opening `showDateRangePicker`. `GlassDatePickerMode.hourAndMinute` is
SwiftUI's name for `GlassDatePickerMode.time`.

### Alert and confirmation dialog

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/alert.png" width="240" alt="alert" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/confirmation-dialog.png" width="240" alt="confirmation dialog" /> <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/glass-dialog.png" width="240" alt="glass dialog" />
</p>

```dart
showGlassAlert(
  context: context,
  title: 'Delete photo?',
  message: 'This photo will be deleted from all your devices.',
  actions: [
    const GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
    GlassDialogAction(
      label: 'Delete',
      role: GlassButtonRole.destructive,
      onPressed: delete,
    ),
  ],
);

showGlassConfirmationDialog(
  context: context,
  title: 'Photo',
  actions: [
    GlassDialogAction(label: 'Share', onPressed: share),
    const GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
  ],
);
```

The alert is a 320-pt glass card centred in the safe area, with its
buttons side by side; without `actions` it has one OK button, as SwiftUI's
`.alert` does. The confirmation dialog is a 240-pt card with its
buttons stacked. As in iOS 26, its cancel action isn't drawn: a tap
outside takes it. On Android they are `AlertDialog`s.

`showGlassAlert` also takes `content` (any widget under the message),
`icon`, `barrierDismissible` (null keeps each platform's default) and
`actionOrder` (`GlassAlertActionOrder.platform` puts Cancel where the
platform does). `GlassDialogAction.subtitle` adds a secondary second line
to a button, in alerts, confirmation dialogs and action sheets.

### Action sheet

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/action-sheet.png" width="240" alt="action sheet" />
</p>

```dart
showGlassActionSheet(
  context: context,
  title: 'Photo',
  message: 'What would you like to do with it?',
  actions: [
    GlassDialogAction(label: 'Share', onPressed: share),
    GlassDialogAction(
      label: 'Delete',
      role: GlassButtonRole.destructive,
      onPressed: delete,
    ),
  ],
  cancel: const GlassDialogAction(
    label: 'Cancel',
    role: GlassButtonRole.cancel,
  ),
);
```

iOS 26's confirmation dialog as SwiftUI draws it on iPhone, measured: a
240-pt glass card with a semibold title, a secondary message and the
actions stacked as capsule buttons. As on iOS, `cancel` is not drawn — a
tap outside takes it. On Android it is a Material 3 modal bottom sheet
with Cancel included.

### Toast

```dart
showGlassToast(
  context,
  message: 'Upload complete',
  icon: CupertinoIcons.checkmark_circle,
  action: GlassToastAction(label: 'View', onPressed: openFile),
);
```

A glass capsule slides in from the top with a spring; swipe up to dismiss,
or wait for `duration` (4 s by default; null keeps it until dismissed).
One toast shows at a time — later calls wait in a queue, and the returned
`GlassToastHandle` dismisses its toast early, shown or still waiting
(`handle.dismiss()`, `await handle.closed`). With Reduce Motion it fades
instead of sliding, and it is announced as a live region. On Android it is a
`SnackBar` through the nearest `ScaffoldMessenger`, otherwise a Material 3
snackbar-styled surface at the bottom of the screen.

### Photos picker

```dart
GlassPhotosPicker(
  label: 'Select Photos',
  maxSelection: 0, // no app cap; Android's system picker still has a maximum
  filter: GlassPhotosPickerFilter.any, // images (default), videos, any
  onPicked: (photos) => setState(() => _photos = photos),
)

// A custom trigger, photos at most 2048 px and JPEG instead of HEIC:
final photos = await pickGlassPhotos(
  maxSelection: 3,
  maxWidth: 2048,
  maxHeight: 2048,
  imageQuality: 85,
  compatibleFormat: true,
);
Image.file(File(photos.first.path));

// Done with the files (after an upload, or on the next launch):
await clearGlassPickedPhotos();
```

SwiftUI's `PhotosPicker(selection:maxSelectionCount:matching:)`. The
trigger is a `GlassButton` (pass `child` for your own label, or `label`
and `icon`); tapping presents the system picker. On iOS that is
`PHPickerViewController`, on Android the system Photo Picker
(`MediaStore.ACTION_PICK_IMAGES`, Android 13+ and 11-12 with the SDK
extension) or the document picker on older versions. Neither needs a
photo library or storage permission, and the package adds no
dependencies. Cancelling, or swiping the picker away on iOS, returns an
empty list (`onPicked` is not called).

The result is a `GlassPickedPhotos`: an ordinary `List<GlassPickedPhoto>`
that also has `droppedCount`, the items chosen beyond `maxSelection` and
left out (only the Android document-picker fallback lets that happen).

Both entry points accept optional `onItemReady: (photo) { ... }` to preview or
upload each file while the rest are importing. `onPicked` and the returned
future still contain the complete batch, so avoid processing the same file
twice. Callback errors are reported through Flutter without stopping import.
An older native plugin delivers these callbacks with the final result; rebuild
the app to enable early delivery.

#### Progress and cancel

```dart
final controller = GlassPhotoImportController();

final photos = await pickGlassPhotos(
  maxSelection: 0,
  controller: controller,
  onProgress: (p) => setState(() => _p = p.fraction), // 0-1, throttled
  onItemReady: (photo) => _grid[photo.index!] = photo,
);
if (photos.cancelled) { /* finished items only */ }

controller.cancel(); // from anywhere, e.g. a "Stop" button
```

`GlassPhotoImportProgress` carries `total`, `completed`, `currentIndex`,
`itemFraction` (null when the size is unknown), `fraction` and `phase`.
`index` is the item's selection order: iOS and Android import in parallel,
so `onItemReady` can arrive out of order and a UI should place items by `index`
(null with an older native plugin). Cancel is not an error: `onError` is not
called, finished items are kept, partial files are deleted and `cancelled` is
set. On `GlassPhotosPicker`, the trigger shows a progress ring while
importing and tapping it cancels; `showProgress` turns the ring off and
`cancelLabel` sets the accessibility label (default "Cancel import").

Use one controller per picker widget. A cancel or progress ring is bound to
the controller of the running pick, and a picker disposed mid-import cancels
its own import.

Each `GlassPickedPhoto` is a copy in the `adaptive_liquid_glass_picker`
folder of the app's temporary (iOS) or cache (Android) directory, with
`path`, `isVideo`, `mimeType`, the upright `width` and `height` (photos
and videos) and, for videos, `duration`. Items arrive in their original
format unless asked otherwise (both on `GlassPhotosPicker` and
`pickGlassPhotos`):
- `maxWidth` / `maxHeight` (pixels) scale larger photos down to fit,
  keeping the aspect ratio.
- `imageQuality` (0-100) re-encodes JPEG and HEIC photos at that quality.
- `compatibleFormat: true` turns HEIC/HEIF photos into JPEG and HEVC
  videos into H.264 `.mp4` (iOS: `AVAssetExportSession`; Android:
  `MediaCodec`, audio copied as is, rotation kept; scaled down, keeping
  the aspect ratio, when the encoder refuses the size). A video that fails to
  convert (no H.264 encoder at any size, an unsupported audio track)
  arrives as HEVC with `conversionFailed: true`. A HEIC/HEIF photo that
  cannot be converted to JPEG also keeps its format with that flag set.
  On Android, codec polling with no progress for 30 seconds also falls back
  to the original video; progressing conversions have no total time limit.

A re-encoded photo is upright and keeps its format where the platform can
write it (iOS: HEIC, JPEG, PNG; Android: JPEG, PNG), else becomes JPEG;
its metadata (EXIF, location) is dropped. GIFs are left as they are. The
app owns the copies: move what it
keeps, and call `clearGlassPickedPhotos()` to delete the folder.
With `onItemReady`, files already delivered remain available if a later import
fails, even when the final future throws. Without it, failed Android batches
remove their session's files. iOS removes partial destinations when copying
fails. Explicit cleanup reports `cleanup_failed` if deletion fails and can be
retried.

### Swipe actions

```dart
GlassSwipeActions(
  key: ValueKey(item.id),
  leading: [GlassSwipeAction(icon: CupertinoIcons.pin_fill, label: 'Pin',
      color: CupertinoColors.systemOrange, onPressed: () => pin(item))],
  trailing: [GlassSwipeAction(icon: CupertinoIcons.trash, label: 'Delete',
      color: GlassSystemColors.red, onPressed: () => delete(item))],
  child: ItemRow(item),
)
```

Swiping a row aside reveals tinted glass capsules with their labels
underneath:
- The row rubber-bands past its actions and springs open or shut.
- A full swipe (`allowsFullSwipe`, the default) runs the outermost action,
  with a haptic as it passes the threshold.
- Only one row is open at a time. A scroll or a tap closes it.
- `groupTag` limits that to rows with the same tag;
  `GlassSwipeActions.closeGroup(tag)` and `closeAll()` close them from code.
- VoiceOver and TalkBack get the actions as custom actions.

### Zoom transition

```dart
GlassZoomSource(
  id: photo.id,
  borderRadius: BorderRadius.circular(16),
  child: GestureDetector(
    onTap: () => pushGlassZoom<void>(context, sourceId: photo.id,
        builder: (context) => PhotoDetail(photo)),
    child: PhotoTile(photo),
  ),
)
```

Like SwiftUI's `.navigationTransition(.zoom(sourceID:in:))`:
- The page grows out of its source and shrinks back into it on pop. The
  timing is fitted to the iOS 26.4 simulator.
- A downward drag or a leading-edge swipe shrinks the page and dismisses
  it. PopScope and inner scrollables are respected.
- Reduce Motion gives a cross-fade. The Material path (`GlassAdaptive`)
  uses a container transform and does not drag.
- For named routes, use `GlassZoomPageRoute`.

### iOS 26 colours

<p>
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components/color-picker.png" width="240" alt="color picker" />
</p>

`GlassSystemColors` holds iOS 26's red, blue, orange and green. Flutter's
`CupertinoColors` still has the iOS 18 values.

## Component fidelity

Every component is measured against its SwiftUI counterpart on the iOS
26.4 simulator, using reference scenes in
`example/ios/Runner/ControlScenes.swift`:
- `tool/reference/measure_components.py` reads the geometry and colours
  into `controls.json`, and `test/reference/` pins the Dart constants to
  it.
- A Flutter twin of each scene (`-twin <scene>`) is scored per component by
  `tool/reference/compare_components.py`, using the fidelity harness's
  measures.

Over 24 component views:

| path | pass | median SSIM | median dE |
|---|---|---|---|
| native glass | 9/24 | 0.960 | 1.11 |
| shader glass | 8/24 | 0.960 | 1.14 |

Passing views: the toggles, slider, toolbar, sheets, stepper and picker
menu. The remaining gaps:
- SF Symbols' weights against CupertinoIcons.
- UIKit's text rendering against Flutter's.
- The popover and menu glass tone.
- The calendar's first weekday, which follows the region.

`GlassChip`, `GlassBadge`, `GlassPageControl` and `GlassProgressIndicator`
are geometry-estimated, not yet measured.

## Adaptive foreground over busy content

By default the label colour follows the theme's brightness. To follow the
content actually behind the glass, wrap that content in a
`GlassBackdropSource`; each group then samples it (a small GPU readback every
250 ms) and `GlassForeground.labelColorOf(context)` switches between dark and
light labels.

```dart
Stack(
  children: [
    GlassBackdropSource(child: photoGrid),
    Align(
      alignment: AlignmentDirectional.bottomCenter,
      child: const Text('Now playing').glassEffect(),
    ),
  ],
)
```

## RTL and accessibility

- **RTL:** every component lays out by the reading direction — insets are
  directional (`EdgeInsetsDirectional`), the tab bar, segmented control,
  slider fill, list chevrons, swipe-action edges and back button all follow
  `Directionality`. The glass light angle is not mirrored, matching iOS.
- **Screen readers:** one semantics node per control; an explicit
  `semanticLabel` replaces the visible text where one exists
  (`GlassButton`, `GlassMenuButton`, `GlassMenuItem`, `GlassPicker`,
  `GlassSearchField`, `GlassTextField`, `showGlassPopover`, and others).
  Tabs, segments and rows are selectable buttons; swipe actions and context
  menus appear as custom actions; toasts are live regions; tapping outside
  a menu or picker is announced as "Dismiss".
- **Reduce Motion:** springs are dropped — the tab bar's lens and pill, the
  toggle thumb, the sheet, the toast (fades instead of sliding) and the
  progress indicator's easing all move or appear without animating.
- **Large text** (Dynamic Type / `MediaQuery.textScaler`): content grows
  and wraps — buttons, chips, fields, pickers, menus, alerts (buttons
  stacked at the accessibility sizes, scrolling when tall), action sheets
  and toasts. Fixed-height chrome keeps its default text size, as iOS's:
  the floating tab bar, the inline navigation title, segmented controls,
  wheels, badges and accessory gauges (the large title still scales).
- **Keyboard:** interactive glass takes focus and shows a focus ring;
  `onPressed` glass and buttons answer Enter and Space.
- **Reduce Transparency** (iOS) turns glass into an opaque surface, as iOS
  does (on iOS 26+ SwiftUI's glass does this itself). Set
  `AdaptiveLiquidGlass.reduceTransparency = true` to force the opaque
  fallback on any platform, native glass included (to test it, or for an
  in-app setting); `null` follows the system.
- **On/Off Labels** (iOS, `MediaQuery.onOffSwitchLabelsOf`) draws the "I"
  and "O" marks on `GlassToggle`'s track, as iOS does, so its state does not
  rest on colour alone. The Material path keeps Material 3's `Switch`.
- **Increase Contrast / high contrast** (`MediaQuery.highContrastOf`) turns
  the Flutter-drawn glass into an opaque surface, so text over it keeps its
  contrast; on iOS 26+ SwiftUI's own glass follows the setting itself, and
  Material is unchanged. Nothing to call — it follows the system. To try it
  without changing device settings, override the `MediaQuery`:

  ```dart
  MediaQuery(
    data: MediaQuery.of(context).copyWith(highContrast: true),
    child: const LiquidGlass(child: Text('Readable on a solid surface')),
  )
  ```

## Testing your app

Under `flutter test` the package's shaders do not load and the iOS
plugin is absent, so which path glass takes depends on the machine.
`GlassTesting` pins it:

```dart
import 'package:adaptive_liquid_glass/glass_testing.dart';

setUp(() => GlassTesting.setUp(iosMajorVersion: 18));
tearDown(GlassTesting.reset);

testWidgets('pays', (tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('Pay'));
  // ...
}, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
```

- iOS before 26 tests the Flutter-drawn glass. iOS 26 picks native glass,
  which widget tests do not draw.
- Android (the default `platform` follows the variant) tests the
  Material path.
- `shaderSupported: false` and `reduceTransparency: true` test the
  degraded and opaque fallbacks.

## Known limitations

Implementation work and measurement criteria for these limits are tracked in
[TODO.md](TODO.md). Platform restrictions remain documented here even when
there is no package-side workaround.

- **Native press is drawn, not SwiftUI's (platform):** Flutter keeps the
  touches, so SwiftUI's own press never runs on native glass. The package
  draws a measured match instead: growth, stretch, light, saturation and,
  under 112 pt, SwiftUI's small-control frost, light hold and release
  spring. On iOS 26.4 (`tool/native/score_press.py`) every recorded scene,
  regular and clear, light and dark, 44 to 300 pt, is within about 2.3/255
  of SwiftUI over the press (from up to 7.7), with growth and stretch
  within a point. What remains is clear glass's refraction, which an
  overlay cannot reproduce, and press styles iOS adds later.
- **Custom-rendered tab bars:** configurations outside the stock native
  icon path above retain the Flutter renderer. Native glass now draws its
  selected tab from the glass beneath (selected-tint |Δ| against the stock
  bar over photos 17.3 → 1.7, greys 24.6 → 2.6) and its unselected labels
  vibrant, taking the glass's chroma (label |Δ| over photos 9.8 → 3.1, dark
  5.9 → 1.9). Its separate native lens still lacks the stock lens's
  dispersive rim, which shows the page refracted past the bar (rim rows
  |Δ| ≈ 21 top / 17 bottom vs ≈ 6 inside): iOS draws it with the private
  `_UILiquidLensView` (`CASDFLayer` glass plus a `CAPortalLayer` of the
  page), which public SwiftUI `Glass` cannot reproduce. Stock native bars use
  the complete system control, including native label vibrancy, real-touch
  edge refraction and dot badges. Bundled glyph templates refresh after font
  loads; arbitrary widgets and custom icon fonts still retain Flutter rendering, including
  glyphs that may extend beyond UIKit's fixed icon box. Cupertino icons retain
  their own glyph shapes.
- **Photos picker:** each item must finish copying into the app's temporary
  or cache directory and any requested conversion before it is usable. Optional
  `onItemReady` delivers completed files early; `onPicked` and the final result
  still wait for the full batch. Very large videos can therefore take time to
  arrive. The trigger shows a progress ring until the batch finishes (tap
  it to cancel); iOS and Android import
  selections in parallel (3 copies, 1 video conversion, 2 photo re-encodes).
  Successful copies stay until `clearGlassPickedPhotos()` or the OS deletes
  them. On Android the
  H.264 conversion (HEVC videos with
  `compatibleFormat`) runs on the device's codecs, slower than real time
  on low-end phones and emulators. A codec polling loop that makes no progress
  for 30 seconds now abandons conversion and returns the original video with
  `conversionFailed`; progressing conversions have no total time limit. When
  the device's H.264 encoder refuses the source size (many stop at 1080p),
  the video is converted at a smaller size (long edge 2560, 1920 or 1280)
  rather than left as HEVC.
  Android uses a killable codec with quarantine: an abandoned codec thread
  may hold a hardware codec until the process exits, and later items skip
  conversion. iOS cannot know a video's codec before the copy, so progress for
  a "compatible" video may jump from 50% to done.
  On iOS a tap on the trigger within about 0.7 s of the system picker's
  Cancel is lost: the out-of-process picker still owns touches while it
  closes, so the tap never reaches the app. Tap again once it has gone.
  Android's system Photo Picker also caps
  selections at its platform maximum, including when `maxSelection` is 0;
  0 removes the app's cap. The Android
  document-picker fallback (before Android 11, or without the SDK
  extension) cannot enforce `maxSelection` in its UI; extra items are
  dropped from the end and counted in `GlassPickedPhotos.droppedCount`.
- **iOS look on Android (`GlassRenderMode.shader`):** needs Impeller.
  Where `ImageFilter.isShaderFilterSupported` is false (Skia, or
  `--no-enable-impeller`, an opt-out Flutter is removing), glass falls
  back to a frosted blur with no lens, rim or merging. GPU memory is the
  limit: under Impeller every shader backdrop renders into full-screen
  offscreen textures whatever the glass's size, about 110-200 MB each on a
  1080x2340 phone, and a screen with 10+ groups drawn group by group
  reached 1.1-3.9 GB and was killed by Android's low-memory killer. So on
  Android all shader glass of a route draws through one shared layer,
  painted after the route: one backdrop capture and one blur per stratum
  (glass over glass starts a new stratum), with each group's content
  composited after its glass. The example Gallery peaks about 0.9 GB over
  idle with every group shader glass (3.9 GB group by group). Limits of
  the layer: non-glass content painted after a group in the same route
  and overlapping its glass draws beneath that glass; wrap such content in
  `GlassOverlayContent` to keep it above (the package's own
  content laid over glass in a sibling, like the tab bar's row and a
  sheet's content, is handled). Menus and `GlassScaffold` use a local
  shared layer that moves with their subtree, keeping batching through
  snapshot and live page transitions. For a route built with Flutter's
  `Scaffold`, wrap its content in `GlassLayerScope(child: Scaffold(...))`
  for the same behavior. Without that scope, snapshot and live page
  transitions draw glass group by group for the transition (a previously
  measured transient peak of about 0.5 GB on the emulator). Memory use
  with the new local scope has not been measured on a device.
  The tab bar's vibrant labels read the layer's glass as
  they do in place (about 100 MB more over the Gallery's run).
  `LiquidGlassThemeData.androidShaderBudget` (default null: no cap) still
  caps the groups that draw group by group; the rest draw a frosted blur.
  Fonts stay Roboto (not SF Pro), and scroll physics,
  the back gesture and haptics stay Android's; making those iOS-like is
  not part of the package.
- **Colour picker sheet:** laid out and coloured as iOS 26.4's
  UIColorPickerViewController, light and dark (measured, saved colours,
  Spectrum map and the eyedropper's loupe included). Its eyedropper captures
  the app under the sheet, including native glass and UIKit views on iOS.
  Android API 26+ also captures ordinary native window views with Flutter's
  image/texture composition or its usual opaque SurfaceView. Android 16+
  (API 36+) also captures above-window Flutter surfaces in their real order
  and lower surfaces fully covered by native views. Full-size surfaces
  inside a `FlutterView`, including through untransformed native containers,
  can also have layout offsets; capture and loupe sampling account for their
  position and ancestor clipping. Custom sizes and native view transforms
  retain Flutter's own drawing.
  Older Android versions also fall back for offset or above-window surfaces;
  other hosts retain that fallback too. Other apps, the status bar and
  separate system/protected surfaces remain outside the capture. Saved colours persist
  locally across launches: natively on iOS and Android, in `localStorage`
  on the web, and in a JSON file in the app's data directory on macOS,
  Windows and Linux; hosts without the native plugin or with unavailable
  storage keep them in memory. An app that passes
  `savedColors` / `onSavedColorsChanged` manages its own storage. A long
  press opens UIKit's context menu to delete one.

## License

MIT — see [LICENSE](LICENSE). The package includes code adapted from
liquid_glass_widgets (MIT); see [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES).
