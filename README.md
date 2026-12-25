# adaptive_liquid_glass

**iOS 26 Liquid Glass for Flutter.** On iOS 26 and later your glass is
drawn by SwiftUI itself, so it looks the same as a native app. Older iOS
gets a shader tuned to match, and Android gets Material 3. One API, and
your app never checks the platform.

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/showcase-light.png" width="880" alt="adaptive_liquid_glass components on iOS 26" />
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/demo.gif" width="300" alt="Adaptive Liquid Glass demo on iOS 26" />
</p>

## Why this package

- **Real SwiftUI glass, not an imitation.** On iOS 26+ each glass group is
  a SwiftUI `GlassEffectContainer`, so dark mode, tints, merging and
  Reduce Transparency come from iOS. In 75 measured scenes it matches
  SwiftUI pixel for pixel (minimum SSIM 0.9996).
- **Checked against SwiftUI side by side.** The recording below puts this
  package next to SwiftUI's own `TabView`.
- **Native-feeling on Android too.** Every widget has a Material 3
  counterpart that uses your `Theme`, so Android users get Android.
  The iOS look on Android is one switch away if you want it.
- **50+ components.** Buttons, bars, sheets, menus, pickers, lists, fields,
  toasts, tips, gauges and more, each with RTL, dark mode and
  accessibility support.

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar-compare.gif?v=0.9.3" width="880" alt="GlassTabBar beside SwiftUI's TabView: press, tap and drag in light and dark, native and shader modes" />
</p>

Top row: SwiftUI's `TabView` on iOS 26.4. Then this package's
`GlassTabBar` in native mode, then in shader mode. Light on the left, dark
on the right. Videos: [real time](https://github.com/AymanOmara/adaptive_liquid_glass/raw/main/screenshots/tabbar-compare.mp4?v=0.9.3),
[4x slow motion](https://github.com/AymanOmara/adaptive_liquid_glass/raw/main/screenshots/tabbar-compare-slowmo.mp4?v=0.9.3).

How it was built and measured:
[I Measured Apple's Liquid Glass Against SwiftUI, Pixel by Pixel — and Brought It to Flutter](https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63)
on Medium.

## Platforms

| Platform | What you get |
|---|---|
| iOS 26 and later | SwiftUI's own Liquid Glass, in platform views behind your widgets |
| iOS 15 to 25 | A fragment-shader glass tuned to SwiftUI's |
| Android 7.0 (API 24) and later | Material 3 surfaces and widgets, or shader glass if you [opt in](#the-ios-look-on-android) |
| Web, macOS, Windows, Linux | The Material 3 path, as on Android, with no native code. `pickGlassPhotos` and SF Symbol images stay iOS and Android only |

Built and measured on iOS 26.4 (iPhone 17 Pro simulator). On iOS 27
only the tab bar, native and drawn, has been matched. Requires Flutter 3.47 or later.

## How close it is to SwiftUI

| Path | Result over 75 scenes |
|---|---|
| Native (iOS 26+, the default) | 75/75 at parity with SwiftUI (minimum SSIM 0.9996, maximum ΔE 0.05) |
| Shader (iOS below 26, or `mode: shader`) | every scene at SSIM ≥ 0.95; median SSIM 0.983, median ΔE 1.19 |

Each component is also measured against its SwiftUI counterpart. The
method, per-component scores and how to re-run it are in
[docs/fidelity.md](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/fidelity.md).

## Getting started

```yaml
dependencies:
  adaptive_liquid_glass: ^0.11.0
  material_ui: ^1.11.1
  cupertino_ui: ^1.1.7 # CupertinoIcons and the other Cupertino names in the examples
```

Requires Flutter 3.47 or later and Dart 3.13 or later. The package builds
on `material_ui` and `cupertino_ui`, so import those, not the deprecated
`package:flutter/material.dart` / `cupertino.dart` (`dart fix --apply`
migrates an app). An app still on `flutter/material.dart` gets its own
copy of `Theme` and `MaterialApp`, so the glass widgets see none of its
theme. If you cannot migrate yet, add the bridge once:
`MaterialApp(builder: GlassMaterialBridge.builder)`.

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

The cookbook examples below also use Cupertino names such as
`CupertinoIcons`, so add `import 'package:cupertino_ui/cupertino_ui.dart';`
when you copy one.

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

Group repeated glass too, or batch it (see the next section).

`spacing` is how close two shapes must be to flow together. The default, 0,
merges only shapes that touch, so a row of buttons stays a row of separate
buttons. Set it to at least the gap between them (here 12) for SwiftUI's
liquid blending.

### Glass in scroll views

On iOS 26 each `GlassGroup` is one native view, and a `LiquidGlass`,
`GlassButton` or `GlassChip` outside a group gets a group of its own. Native
views are slow to create, so twenty chips are twenty views. Debug builds
print a warning when more than 8 are alive.

Put one `GlassBatch` around them. They then share one native view. Nothing
merges: each shape looks and behaves as before.

```dart
SingleChildScrollView(
  child: GlassBatch(
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in tags) GlassChip(label: tag, onSelected: (_) {}),
      ],
    ),
  ),
)
```

- Put the batch **inside** the scroll view, around the scrolled content.
  Glass in a scroll view does not join a batch outside it.
- Glass the batch cannot draw correctly keeps its own view: over a coloured
  or overlapping widget, partly clipped, rotated, or in an overlay.
- `LiquidGlassThemeData(batchImplicitGroups: true)` also places a batch in
  `GlassSheet` content and `GlassScaffold` bodies, and lets a native
  `GlassGroup` take more than 16 members.
- When shader glass floats over the scroll view (a tab bar drawn by the
  shader), the glass inside the scroll view draws shader glass too. A native
  view under it would turn the bar grey. You do not have to do anything.
- On Android and older iOS a `GlassBatch` only lays out its child.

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
(see [Tab bar](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/cookbook.md#tab-bar)).

The package has a small Kotlin plugin on Android for one job: the system
photo picker behind `GlassPhotosPicker` (see [Photos picker](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/cookbook.md#photos-picker)).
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
Android. The example app shows them on several pages; see
[`example/README.md`](example/README.md).

| Widget / function | What it is | Material 3 on Android |
|---|---|---|
| `LiquidGlass`, `GlassEffect.glassEffect` | Glass behind any child; SwiftUI's `.glassEffect(_:in:)` | Surface (table above) |
| `Glass`, `GlassVariant` | The material: `regular`, `clear`, `identity` (none), `.tint()`, `.interactive()` | Variant mapping (table above) |
| `GlassShape` | The outline: capsule, circle, `rect(r)`, `concentric()` | Same shape as a border |
| `GlassGroup` | Neighbouring glass drawn in one pass; blends and morphs | Layout only (no merging) |
| `GlassBatch` | Ungrouped glass shares one native view on iOS 26; nothing merges | Layout only |
| `GlassTransition` | How glass appears and leaves inside a group (`glassEffectTransition`) | — |
| `LiquidGlassTheme`, `LiquidGlassThemeData` | Optional app-wide defaults (`defaultGlass`, `defaultMode`, `lightAngle`, `batchImplicitGroups`, `supportLiquidGlassOnAndroid`, `androidShaderBudget`, `constants`) | — |
| `GlassRenderMode` | Force `auto`, `shader`, `native` or `material` for a subtree | — |
| `AdaptiveLiquidGlass.initialize` | Optional: preload the shaders in `main()` | no-op |
| `AdaptiveLiquidGlass.reduceTransparency` | Override the system's Reduce Transparency (null follows it) | already opaque |
| `GlassAdaptive` | Your own widget on the Material path, the glass one elsewhere | your `material` builder |
| `GlassEffectivePath` | The path a widget takes, returned by `GlassAdaptive.pathOf` | — |
| `GlassSurface` | The colour of a glass surface (`colorOf`), for contrast checks | exact Material colour |
| `GlassMaterialBridge` | For apps on `flutter/material.dart`: fallbacks, dialogs and pickers take the app's theme and locale | this is for the Material path |
| `GlassLayerScope` | Keeps Android shader glass batched inside a route during page transitions | — |
| `GlassBackdropSource`, `GlassForeground` | Adaptive label colour over busy content | — |
| `GlassLabelStyle` | One colour and weight for the text and icons below it, as on glass | — |
| `GlassOverlayContent` | Content laid over glass from outside its group stays above it on Android's shared layer | — |
| `GlassSystemColors` | iOS 26's red, blue, orange, green, purple, cyan and teal | — |
| `GlassButton` (`+ .icon`), `GlassButtonRole`, `GlassButtonStyle`, `GlassButtonShape`, `GlassControlSize`, `GlassControlSizeScope` | SwiftUI's glass, prominent, bordered, borderless and plain buttons, roles, sizes, shapes, loading | `FilledButton` / `IconButton` / `TextButton` |
| `GlassFloatingActionButton` (`+ .extended`) | The screen's primary action: a large prominent glass circle, or capsule with a label | `FloatingActionButton` |
| `GlassControlGroup` (`+ .menu`) | SwiftUI's `ControlGroup`: related buttons merged into one capsule, or one button opening them as a pull-down | Material 3 segmented surface |
| `GlassBackButton` | Circular glass chevron that pops the route | `BackButton` |
| `GlassNavigationBar`, `SliverGlassNavigationBar`, `GlassScrollEdgeStyle`, `GlassBarItem` | Inline and large-title nav bars, no bar background; `scrollEdgeStyle` blurs content scrolled under | `AppBar` / `SliverAppBar.large` |
| `GlassScrollEdge`, `GlassScrollEdgePosition` | The scroll edge effect on its own, for a bar you build | a surface-coloured fade |
| `GlassPageColor`, `GlassPageColorHost` | Tells the scroll edges which colour a page paints, so they fade to it | — |
| `GlassLargeTitleScrollView` | Large-title bar over a body that scrolls itself (`ListView`, paged list), so the title still collapses | `SliverAppBar.large` in a `NestedScrollView` |
| `GlassScaffold`, `GlassBottomAccessory` | An iOS 26 screen in one widget; the Music-style mini-player slot | Same layout, Material bars |
| `GlassSplitView`, `GlassSplitViewController`, `GlassSplitViewColumn`, `GlassSplitViewSidebarButton`, `GlassSplitViewVisibility` | `NavigationSplitView`: sidebar, optional content column and detail side by side; one pushed column on a compact screen | flat surface sidebar with a divider |
| `GlassInspector` | `.inspector`: a trailing column beside the page at regular width, a sheet on an iPhone | Material 3 surface column / modal bottom sheet |
| `GlassToolbar`, `GlassToolbarSpacer` | The floating bottom toolbar, merged capsules | Material buttons |
| `GlassKeyboardToolbar` | Items on the keyboard while a field has focus (`.keyboard` placement) | Full-width surface bar |
| `GlassSafeAreaBar`, `GlassSafeAreaEdge` | `.safeAreaBar(edge:)`: a bar on any edge that insets the content, with the scroll edge effect | same layout; the bar's widgets fall back |
| `GlassBottomActionBar` | A sticky bottom bar for a page's main actions (checkout, save); actions share the width after an optional `leading` | same layout; the buttons fall back |
| `GlassTabBar`, `GlassTabBarItem`, `GlassMaterialTabBarStyle`, `GlassTabBarStyle`, `GlassTabBarMinimizeBehavior` | iOS 26's floating tab bar, draggable lens, `onSearch` tab | `NavigationBar`, floating or edge to edge |
| `GlassToggle` | iOS 26's switch, glass lens thumb | `Switch` |
| `GlassToggleButton` | `Toggle` with `.toggleStyle(.button)`: a glass button tinted while on | `FilledButton` while on, `FilledButton.tonal` off |
| `GlassSlider` | Slider with a glass lens thumb, optional `divisions`, horizontal or vertical | `Slider` |
| `GlassRangeSlider`, `GlassRangeValues` | Two-thumb range slider on the same track (SwiftUI has none) | `RangeSlider` |
| `GlassSegmentedControl`, `GlassSegment` | Segmented control, sliding lens | `SegmentedButton` |
| `GlassStepper` | Minus/plus capsule stepper | pair of icon buttons |
| `GlassPicker`, `GlassPickerItem`, `GlassPickerStyle` | Menu, inline, navigation-link or palette (segmented) picker | `DropdownButton` / `SegmentedButton` |
| `GlassWheelPicker` | `.pickerStyle(.wheel)`: scrolling rows under a clear-glass selection band, haptics | `ListWheelScrollView` on a Material surface |
| `GlassDateWheel`, `GlassDatePickerMode` | `.datePickerStyle(.wheel)`: date, time or both as wheel columns under one glass band | Material 3 surface, primary-container band |
| `GlassDatePicker`, `GlassDatePickerStyle` | Compact date picker opening a glass calendar | text button + `showDatePicker` |
| `GlassDateRangePicker` | A range of days: a capsule opening the range sheet, or the range calendar inline | text button + `showDateRangePicker` |
| `GlassMultiDatePicker`, `GlassCalendar.multiple` | `MultiDatePicker`: any set of separate days, each on a blue circle | deletable chips + `showDatePicker` |
| `showGlassDatePicker`, `showGlassDateRangePicker`, `GlassCalendar` (`.range`), `GlassCalendarRangeChanged` | The calendar sheet for one date or a range | `showDatePicker` / `showDateRangePicker` |
| `showGlassTimePicker`, `GlassTimeOfDay` | Hour and minute wheels in a glass sheet | `showTimePicker` |
| `GlassMenuButton`, `GlassMenuItem`, `GlassMenuPlacement` | Pull-down glass menu from an icon button | `MenuAnchor` |
| `GlassMenuController` | Drives a menu from an outer gesture: slide-to-select (`glideTo`) | open/close only |
| `GlassContextMenu` | Long-press lifts the child and opens the glass menu | popup menu |
| `GlassPopoverAnchor`, `showGlassPopover` | SwiftUI's iPhone popover: a glass bubble over its anchor | Material surface bubble |
| `showGlassAlert`, `GlassDialogAction`, `showGlassValueAlert`, `GlassAlertActionOrder` | iOS 26 alert: centred glass card, buttons side by side | `AlertDialog` |
| `showGlassTextInputAlert`, `showGlassTextPrompt`, `GlassAlertTextField` | An alert with text fields; completes with what was typed | `AlertDialog` with `TextField`s |
| `showGlassConfirmationDialog` | Small glass card, actions stacked; cancel taken by a tap outside | `AlertDialog` |
| `showGlassActionSheet` | iOS 26's confirmation dialog on iPhone: stacked capsule buttons | modal bottom sheet |
| `showGlassSheet`, `GlassSheet`, `GlassSheetDetent` | Modal sheet with detents (`medium`, `large`, `fraction`, `height`) | modal bottom sheet |
| `showGlassScrollableSheet`, `GlassScrollableSheetBuilder` | A sheet around a list: dragging down at the top closes it | `DraggableScrollableSheet` |
| `showGlassFullScreenCover`, `GlassFullScreenCoverHandle`, `GlassFullScreenCoverDragConfiguration` | `.fullScreenCover`: opaque edge-to-edge modal sliding up | full-screen `Dialog` |
| `pushGlassZoom`, `GlassZoomPageRoute`, `GlassZoomSource`, `GlassZoomSourceState` | `.navigationTransition(.zoom)`: the page grows out of its source and shrinks back; drag to dismiss | container transform, no drag |
| `showGlassToast`, `GlassToastAction`, `GlassToastHandle`, `showGlassToastOn` | Glass capsule toast from the top, queued, swipe to dismiss | `SnackBar` |
| `GlassTextField` (`+ .password`) | Text field in a glass capsule; password with an eye button | `TextField` |
| `GlassTextSelectionToolbar` | iOS 26's glass edit menu (Cut, Copy, Paste) over selected text; the default in glass text fields | `AdaptiveTextSelectionToolbar` |
| `GlassTextEditor` | Scrolling multi-line editor in a glass rounded rect (SwiftUI `TextEditor`) | filled `TextField` |
| `GlassScrollIndicators`, `GlassScrollIndicatorVisibility` | UIKit-style scroll indicators (SwiftUI `.scrollIndicators`) | `Scrollbar` |
| `GlassSearchField` | Search capsule with magnifier and clear button | `SearchBar` |
| `GlassSearchable`, `GlassSearchController`, `GlassSearchSuggestion`, `GlassSearchablePlacement`, `GlassSearchSuggestionRow`, `SearchCancelButton` | `.searchable`: field with a springing Cancel, suggestions listed in place of the content, scopes; bottom or navigation-bar placement | `SearchAnchor` |
| `GlassListSection`, `GlassListTile` | Inset-grouped list, like Settings; rows with leading/title/value/trailing | `Card` of `ListTile`s |
| `GlassToggleListTile` | A list row with a switch; a tap anywhere flips it | `SwitchListTile` |
| `GlassForm` | SwiftUI's `Form`: list sections on the grouped background, scrolling, with a focused field kept above the keyboard | Material cards on the theme's surface |
| `GlassGroupBox` | SwiftUI's `GroupBox`: a bold label over content on a rounded platter; nests a level lighter | filled `Card` |
| `GlassSidebarList`, `GlassSidebarSection`, `GlassSidebarItem`, `GlassSidebarLayout` | SwiftUI's `.listStyle(.sidebar)`: collapsible sections of icon rows with a selection; platters on iPhone, a rounded fill in an iPad split view's sidebar | `ListTile`s under expandable headers |
| `GlassPlainList`, `GlassPlainListSection` | SwiftUI's `.listStyle(.plain)`: full-width rows, inset hairlines, sticky headers | `ListTile`s with dividers and subheaders |
| `GlassDisclosureGroup` | SwiftUI's DisclosureGroup: a list row with a rotating chevron that expands its rows | `ExpansionTile` |
| `GlassEmptyState` (`+ .search`) | ContentUnavailableView: icon, title, description, actions | plain centred column |
| `GlassTipView`, `GlassPopoverTip`, `GlassTipController`, `GlassTip`, `GlassTipAction`, `GlassTipDismissReason` | TipKit's `TipView` and `.popoverTip`: image, title, message, actions, close; shown once | Material 3 card |
| `GlassChip` | Capsule chip with selected state and delete button | `FilterChip` / `InputChip` |
| `GlassBadge` | Red count capsule (dot when empty) on a child's top trailing corner | `Badge` |
| `GlassActivityIndicator` | iOS's spinner on its own (`ProgressView()` with no value) | `CircularProgressIndicator` |
| `GlassPageControl` | Page dots on a glass capsule; tap and scrub | row of Material dots |
| `GlassPageView`, `GlassPageIndexDisplayMode` | `TabView` with `.page`: swiping pages with page dots above the bottom safe area | Material 3 dots |
| `GlassProgressIndicator`, `GlassProgressStyle` | Linear bar on a glass track, or ring/spinner | `LinearProgressIndicator` / `CircularProgressIndicator` |
| `GlassGauge`, `GlassGaugeStyle` | SwiftUI's Gauge: linear capacity, accessoryCircular, accessoryCircularCapacity | `LinearProgressIndicator` / `CircularProgressIndicator` |
| `GlassSwipeActions`, `GlassSwipeAction` | List swipe actions: tinted capsules, full swipe, haptic | iOS layout, Material colour |
| `GlassPhotosPicker`, `pickGlassPhotos`, `GlassPickedPhoto`, `GlassPickedPhotos`, `GlassPhotosPickerFilter`, `clearGlassPickedPhotos` | SwiftUI's `PhotosPicker`: the system photo picker; items come back as local files | Material 3 button, Android Photo Picker |
| `GlassPhotoImportController`, `GlassPhotoImportProgress`, `GlassPhotoImportPhase` | Watch or cancel an import of picked items | same |
| `GlassLabel` (`+ .text`), `GlassLabelLayout` | SwiftUI's `Label`: icon and title, coloured like a vibrant label on glass | icon and text row, Material 3 sizes |
| `GlassLink`, `GlassShareLink` | SwiftUI's `Link` and `ShareLink`: glass triggers; your app opens the URL or share sheet | Material 3 button |
| `GlassPasteButton` | SwiftUI's `PasteButton`: pastes the clipboard's text, disabled when it holds none | Material 3 button |
| `GlassColorPicker` | SwiftUI's `ColorPicker` row opening a glass sheet laid out as UIKit's: grid, spectrum and RGB/hex sliders, opacity, saved colours, eyedropper | `ListTile` and modal bottom sheet |
| `GlassRefresh`, `SliverGlassRefresh`, `GlassRefreshScrollPhysics`, `GlassRefreshIndicator` | `.refreshable`: pull to refresh around a scrollable, or as a sliver; UIScrollView's rubber band under the pull | `RefreshIndicator` |
| `GlassSymbol` | An SF Symbol drawn by iOS at run time (never bundled) | its `fallback` |
| `MultiDatePickerMetrics`, `PasteButtonMetrics`, `SidebarMetrics`, `TextFieldMetrics`, `TextSelectionToolbarMetrics`, `ToggleButtonMetrics` | Sizes and spacings the widgets use, to line up your own | — |

## Cookbook

One short example for every component, from a glass button to the photos
picker, is in [docs/cookbook.md](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/cookbook.md). The
example app's Gallery (`flutter run -t lib/gallery.dart` from `example/`)
runs the basic ones.

## Screenshots

The screenshot gallery shows the example app on iOS 26.4 in light and dark
modes. Plain backgrounds make the controls easier to inspect; photo backgrounds
show the glass effect over imagery.

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/components-demo.gif" width="880" alt="Three iPhones running the example app: controls in light mode, an alert and a sheet in dark mode, and the tab bar turning into a toolbar" />
</p>

Video: [components demo](https://github.com/AymanOmara/adaptive_liquid_glass/raw/main/screenshots/components-demo.mp4).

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

<p align="center">
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar.gif" width="400" alt="GlassTabBar: press, tap and drag the lens across three tabs" />
  <img src="https://raw.githubusercontent.com/AymanOmara/adaptive_liquid_glass/main/screenshots/tabbar-light.gif" width="400" alt="GlassTabBar in light mode: white glass bar with a blue tint on a white page" />
</p>

## Performance

What costs the most, and how to keep it low:

- **iOS 26+:** every `GlassGroup` hosts one native view, which is costly
  to create. Put neighbouring glass in one `GlassGroup`, and repeated
  glass (list rows, chips) in a `GlassBatch`
  (see [Glass in scroll views](#glass-in-scroll-views)). Debug builds warn when more
  than 8 groups are alive at once.
- **Shader glass:** under Impeller each shader backdrop renders into
  full-screen offscreen textures, about 110-200 MB of GPU memory each on a
  1080x2340 phone. On Android all shader glass of a route therefore draws
  through one shared layer; the example Gallery peaks at about 0.9 GB over
  idle with every group as shader glass.
- **Material 3 (Android default):** no glass code runs, so it costs what
  the matching Material widgets cost.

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

The main ones, in short. The full list, with measurements, is in
[docs/known-limitations.md](https://github.com/AymanOmara/adaptive_liquid_glass/blob/main/docs/known-limitations.md).

- **Native press:** Flutter keeps the touches, so the press effect on native
  glass is drawn by the package to match SwiftUI's, within about 2.3/255.
- **Tab bar lens:** custom tab bars keep the Flutter renderer, and the
  native lens lacks the stock bar's refracted rim, which needs a private
  iOS view.
- **iOS look on Android:** needs Impeller. Without it glass falls back to a
  frosted blur. GPU memory is the limit, as described under Performance.
- **Photos picker:** large videos take time to copy and convert before
  they arrive, and Android's picker caps how many items can be picked.
- **Colour picker eyedropper:** it can capture only the app itself, not
  other apps or the status bar.

## License

MIT, see [LICENSE](LICENSE). The package includes code adapted from
liquid_glass_widgets (MIT); see [THIRD_PARTY_NOTICES](THIRD_PARTY_NOTICES).
