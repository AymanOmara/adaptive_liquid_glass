# Handover: the Wirdi gaps (branch `feature/wirdi-gaps`)

This file is for whoever tests this branch next, a person or a local
Claude Code session. Read it top to bottom before running anything.

## What this branch is

Wirdi (Flutter, `GetMaterialApp`, so still on `package:flutter/material.dart`)
moved to adaptive_liquid_glass 0.9.3 on iOS and hit 14 gaps. This branch
adds all 14 to the package, each with a Material fallback for Android.

- Base: `main` at 15682d0 (Release 0.9.3).
- Not merged, not released, version not bumped. One change is breaking
  (the `RangeValues` export), so the next release should be **0.10.0**,
  not 0.9.4.
- Built and tested on Linux with Flutter 3.50.3 only. **Nobody has looked
  at any of it on an iPhone, an iOS simulator or an Android device yet.**
  That is the main job of this handover.

Rules for this testing round: do not publish to pub.dev, do not merge to
`main`, do not tag a release. Commit fixes to this branch (or a branch off
it) and say what you changed.

## Set up

```sh
git fetch origin
git checkout feature/wirdi-gaps
flutter --version            # 3.50.x expected
flutter pub get
(cd example && flutter pub get)
```

## Automated checks (run these first)

```sh
flutter analyze                       # package: expect "No issues found!"
(cd example && flutter analyze)       # example: expect "No issues found!"
dart format --set-exit-if-changed lib test example/lib example/test
flutter test                          # expect all to pass (2,130 on Linux)
(cd example && flutter test)          # includes wirdi_gaps_demo_test.dart
```

The tests that cover this branch:

| File | Covers |
| --- | --- |
| `test/api/wirdi_gaps_test.dart` | items 3, 4, 6, 7, 8, 9, 10, 11, 12, 14 on both paths |
| `test/dialog/glass_text_input_alert_test.dart` | item 1 |
| `test/date_picker/show_glass_time_picker_test.dart` | item 2 |
| `test/sheet/glass_scrollable_sheet_test.dart` | item 5 |
| `test/material/glass_material_bridge_test.dart` | item 13, incl. flutter/material `ListTile`s inside sheets and alerts |
| `example/test/wirdi_gaps_demo_test.dart` | the demo page below, iOS and Android |

Widget tests prove the logic and that nothing throws. They do not prove
the look, the feel of gestures, or the keyboard. That is what the manual
pass is for.

## The demo page (manual testing)

`example/lib/wirdi_gaps_demo.dart` puts every new API on one page. It is
deliberately a **plain `flutter/material` `MaterialApp`** with only
`builder: GlassMaterialBridge.builder` added, the same setup as Wirdi.

```sh
cd example
flutter run -t lib/wirdi_gaps_demo.dart                              # default path
flutter run -t lib/wirdi_gaps_demo.dart --dart-define=MODE=material  # force Material
flutter run -t lib/wirdi_gaps_demo.dart --dart-define=DARK=true      # dark mode
flutter run -t lib/wirdi_gaps_demo.dart --dart-define=RTL=true       # Arabic, right to left
```

Run it on:

1. an **iOS 26** simulator or iPhone (native glass path),
2. an **iOS 18** simulator if available (shader glass path),
3. an **Android** emulator or phone (Material path),
4. each of those once with `DARK=true` and once with `RTL=true`.

The line pinned at the top of the page shows what each alert or picker
returned. Check each row:

| # | Row on the page | What to check |
| --- | --- | --- |
| 1 | Rename / Count | Alert opens above the keyboard, first field focused with its text selected. OK stays grey until the input is valid (Count: a number from 1 to 1000). Keyboard is a number pad for Count. Max length 20 on Rename. Return moves to the next field, Done on the last one confirms. Cancel returns `null`. |
| 2 | Pick a reminder time | iOS: hour and minute wheels in a glass sheet, 5-minute steps, AM/PM in a 12-hour locale, 24-hour when the phone is set to it. Android: Material clock dialog. RTL: wheels and buttons mirror correctly. |
| 3 | Progress | Ring is 44 pt, 5 pt stroke, green on a pale green track; "Add 10%" moves ring and bar. Middle ring spins (indeterminate). |
| 4 | Speed chip | Tapping your own chip opens the glass menu; the current speed has a check mark; choosing one updates the chip. |
| 5 | 60-row sheet | Most important gesture test. Opens at medium. Dragging up grows the sheet to large first, then the list scrolls. With the list at the top, dragging down shrinks the sheet, then closes it. A fling should feel like iOS's. Compare with a SwiftUI `.sheet` + `List` if you can. |
| 6 | Daily reminder | Tapping anywhere on the row flips the switch, not only the switch itself. |
| 7 | Day / Week / Month | Plain string segments render and select. |
| 8 | Search | Type, then tap the clear button: the top line says "onClear called". On Android the clear button only shows because `onClear` is set. |
| 9 | Sliders | Value bubble above the thumb while dragging the first slider. The second (compact) fits a 24 pt row and shows a time bubble like "1:24". Check the thin style looks right next to an audio player. |
| 10 | Spinners | Fit 12, 16 and 24 pt boxes without overflowing. |
| 11 | Toasts | Both toasts show, though neither call has a page context. |
| 12 | Remind me in… | Alarm icon above the title. "1 hour" returns 60, Cancel returns `null`. |
| 13 | Whole page | Alerts, sheets, pickers and Material fallbacks use the app's green colour scheme, dark mode and Arabic labels, with no second theme or extra delegates. |
| 14 | Whole page | It imports both `flutter/material` and the package with no `RangeValues` ambiguity. |

## Wiring it into Wirdi

1. Point Wirdi's `pubspec.yaml` at this branch, either a local path to
   this checkout or:

   ```yaml
   adaptive_liquid_glass:
     git:
       url: https://github.com/AymanOmara/adaptive_liquid_glass.git
       ref: feature/wirdi-gaps
   ```

2. Add the bridge once, keeping any builder Wirdi already has:

   ```dart
   GetMaterialApp(
     // ...
     builder: GlassMaterialBridge.builder,
     // or, with an existing builder:
     // builder: (context, child) =>
     //     GlassMaterialBridge(child: EasyLoading.init()(context, child)),
   );
   ```

3. Replace `RangeValues` from the package with `GlassRangeValues` (same
   type) wherever Wirdi passed or received one.
4. The time picker takes and returns `GlassTimeOfDay`
   (`GlassTimeOfDay(hour: 5, minute: 30)`, `.fromDateTime`, `.on(date)`),
   not Material's `TimeOfDay`, because `flutter/material` and
   `material_ui` each have their own `TimeOfDay`.
5. Remove any workaround Wirdi added for these gaps, then run Wirdi's own
   tests and click through the screens that use them.

## The new API, item by item

| # | Ask | API | Main files |
| --- | --- | --- | --- |
| 1 | Text-input alert | `showGlassTextPrompt`, `showGlassTextInputAlert` with `GlassAlertTextField`; `GlassDialogAction.enabled` (a `ValueListenable<bool>`) for any alert | `lib/src/dialog/show_glass_text_input_alert.dart`, `glass_dialog_action.dart`, `glass_dialog_button.dart`, `glass_dialog_route.dart` (keyboard inset) |
| 2 | Time picker | `showGlassTimePicker`, `GlassTimeOfDay` | `lib/src/date_picker/show_glass_date_picker.dart`, `glass_time_of_day.dart` |
| 3 | Progress | `GlassProgressIndicator(...trackColor, size, strokeWidth)` | `lib/src/progress/glass_progress_indicator.dart` |
| 4 | Menu from own child | `GlassMenuButton.custom(builder: (context, open) => ...)`; `GlassMenuItem.checked` marks the current value | `lib/src/menu/glass_menu_button.dart` |
| 5 | Draggable sheet with a list | `showGlassScrollableSheet(builder: (context, scrollController) => ...)` | `lib/src/sheet/show_glass_sheet.dart`, `sheet_scroll.dart`, `glass_sheet_frame.dart` |
| 6 | Switch row | `GlassToggleListTile` | `lib/src/list/glass_toggle_list_tile.dart` |
| 7 | String segment | `GlassSegment.text(value:, text:)` | `lib/src/controls/glass_segment.dart` |
| 8 | Search clear | `GlassSearchField.onClear` | `lib/src/search/glass_search_field.dart` |
| 9 | Slider bubble, compact | `GlassSlider.label`, `GlassSlider.compact` | `lib/src/controls/glass_slider.dart`, `slider_track.dart`, `slider_geometry.dart` |
| 10 | Spinner in small parent | `GlassActivityIndicator.fit()` | `lib/src/activity_indicator/glass_activity_indicator.dart` |
| 11 | Toast without context | `showGlassToast(navigatorKey.currentContext!, ...)` now works; `showGlassToastOn(navigatorState, ...)` | `lib/src/toast/show_glass_toast.dart` |
| 12 | Alert icon + typed values | `icon:` (already existed); `GlassDialogAction.value` + `showGlassValueAlert<T>` | `lib/src/dialog/show_glass_alert.dart` |
| 13 | Work under flutter/material | `GlassMaterialBridge` / `.builder`, `glassThemeFromLegacy`; `GlassModeBuilder` adds a transparent `Material` when none; `GlassLegacySurfaceScope` gives flutter/material widgets their `Material` inside the package's sheets, alerts and popovers | `lib/src/material/glass_material_bridge.dart`, `lib/src/core/legacy_surface.dart`, `ios_page_text.dart`, `glass_mode_builder.dart` |
| 14 | RangeValues clash | barrel no longer exports material_ui's `RangeValues`; `GlassRangeValues` typedef | `lib/adaptive_liquid_glass.dart`, `lib/src/controls/glass_range_values.dart` |

## Where to look hardest

- **Item 5, the sheet gesture.** The hand-off between list scroll and
  sheet drag is custom (`SheetScrollController` in `sheet_scroll.dart`,
  modelled on `DraggableScrollableSheet`). Tests check positions, not feel.
  Try slow drags, flings, and changing direction mid-drag.
- **Item 13, the bridge.** It copies the colour scheme, text theme,
  platform, density, scaffold/canvas/card/divider colours and the
  Cupertino primary colour. It does **not** copy component themes
  (`inputDecorationTheme`, `dialogTheme`, `switchTheme`, etc.). If Wirdi
  customises those, the Material fallbacks will not follow them. Check the
  Android screens against Wirdi's own widgets.
- **Flutter/material widgets inside glass surfaces.** Found while writing
  this handover: a Wirdi `ListTile` inside `showGlassSheet`,
  `showGlassScrollableSheet` or an alert's `content` threw "No Material
  widget found" on both paths, because those surfaces only carried a
  `material_ui` `Material`. Fixed on this branch (`legacy_surface.dart`)
  and covered by tests, but check Wirdi's own sheets on a device.
- **Item 1 and the keyboard.** The alert moves up by the keyboard inset.
  Check on a small iPhone (SE size) with two fields and large text.
- **Item 9 on a device.** The bubble and the compact track are drawn by
  the package, not by iOS; compare them with the iOS Music app scrubber.
- **Item 11 with GetX.** Try `showGlassToast(Get.context!, ...)` and
  `Get.key.currentState` with `showGlassToastOn`.

## Commits on this branch

```
f2ac9ca  string segments, search onClear, fitting spinner, toast from a navigator,
         alert values, progress styling, toggle row, custom menu opener
e3b3548  GlassSlider value bubble and compact style
0f2c488  text-input alert and actions that wait for valid input
f0d11f3  showGlassTimePicker with a Material fallback
3d79630  showGlassScrollableSheet
b35694d  GlassMaterialBridge
e7831e6  tests and changelog
(next)   demo page, this handover, flutter/material rows in glass surfaces
```

`CHANGELOG.md` lists everything under "Unreleased".

## Reporting back

When you are done, write down for each row of the manual table: device and
OS, glass or Material path, light/dark/RTL, pass or what was wrong (a
screenshot helps). Put fixes in separate commits on this branch with a
test for each.
