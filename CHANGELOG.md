## 0.12.0

- On iOS 27 the stock `GlassTabBar` is the system's own bar, as on iOS 26. It used to be drawn by Flutter with iOS 26's look, which is frostier and has a lighter selected pill in dark mode.
- The drawn tab bar (`GlassRenderMode.shader`, or a bar with custom colours or sizing) takes iOS 27's look on iOS 27: frostier glass, a fainter shadow, a thin outline, a pill that darkens in dark mode, and a dark bar that brightens while held. The page behind it shows through sharp, bends along the edge as iOS 27's does, and is softened inside the pill. Its outline follows iOS 27's own capsule, whose flat sides ease into the round ends. The held pill moves as iOS 27's does: it stretches as it sets off, runs slightly past the tab and settles back, with a thin rainbow around it. A tab's `activeIcon` now changes together with its tint. iOS 26 and earlier, and Android, look the same as before.
- Builds no longer print a "Shader Warning" about multiple `return` statements for the package's shaders. They look the same.
- On Android, shader glass that starts hidden or faded out (a page behind a launch screen, `Offstage`, a fade from nothing) draws as soon as it shows. A `GlassTabBar` there used to stay without its glass and tabs until it was touched.
- Tapping a tab costs less: the tabs are no longer built again from nothing on each tap, each frame rebuilds only the tabs whose look changes, and iOS 27's lens keeps one shader for the whole press. The bar looks the same.

## 0.11.1

- Shader glass inside an `Opacity` or `FadeTransition` keeps its background. Glass with a label used to lose it, or draw it in the wrong place, until the fade ended. Glass alone in its fade looks the same as iOS's own; glass that shares its fade with other widgets (a card, a dialog) is drawn frosted without blur or refraction while the fade runs.

## 0.11.0

Scrolling and native glass on iOS 26:

- Shader glass that floats over a page (a `GlassTabBar` with custom text sizing, a shader navigation bar) no longer turns grey, or shows grey patches, while native glass scrolls under it. Glass inside such a scroll view now draws shader glass from its first frame; before, each piece switched as it reached the bar. A `GlassBatch` in the same place gives its glass back in the same way.
- Native glass next to shader glass in the same scroll view (one shader chip in a row of native ones) no longer blanks or turns grey each time the row scrolls into view, with or without a `GlassBatch`.
- Shader glass that hangs off the right or bottom edge of the screen (a chip scrolling in from the side) keeps its brightness, as iOS's does. It used to turn grey.
- Glass in a sheet or route above a page with a shader bar keeps its native glass. It used to lose it to a bar on the page below.
- Native glass no longer redraws while it only scrolls, and one shape changing in a batch redraws only that shape. A view is shown once its glass is really on screen.
- The system tab bar stays the system's through a rotation.
- Scrolling shader glass costs less: a repaint that changes nothing keeps its filter, unchanged constants are packed once, and glass groups on one page share a backdrop readback.
- Glass turned to `Glass.identity` leaves its group's drawing, and equal `GlassConstants` compare equal again after JSON.

Sheets, alerts and menus:

- **Behaviour change:** glass sheets rise above the keyboard, up to the large detent, inset their content and return to their detent afterwards, as SwiftUI's do. Content sees `MediaQuery.viewInsets.bottom` as 0, so remove any keyboard padding taken from a context outside the sheet. Dragging the sheet down closes the keyboard.
- A sheet dragged below its lowest detent slides down instead of squeezing its content, and sheets fade under Reduce Motion.
- An alert with tall `content` scrolls on a small window instead of overflowing. Alerts and confirmation dialogs name their route for screen readers. A confirmation dialog whose only action is Cancel draws it.
- Menus with more items than fit scroll and stay on screen, with the keyboard open too.
- `showGlassToast` works on the Material path on a page without a `Scaffold`, and shows once in a `GlassSplitView` instead of in every column.
- `showGlassSheet` takes `useRootNavigator`. The time picker sheet keeps the theme of the page that opened it.
- Popovers, context menus, tips and menus follow their anchor through a rotation. Two tips eligible together show one at a time, and Escape closes a glass menu.
- On a 320-pt wide phone, or one on its side, the picker sheets, popovers and the Material text alert fit or scroll instead of overflowing.

Look:

- Shader glass in navigation bars is drawn in the measured iOS 26.4 bar material: over a black page it is now as dark as iOS's (#131313, it was a visible grey), over white as white, and over pictures it keeps the page's colour. An app's own `GlassConstants` are unchanged.
- Small shader glass (up to 64 pt on its shorter side) has its own measured material, so buttons and chips over dark pages are as dark as iOS's.
- Navigation bar items sit where SwiftUI's do. The buttons and inline title were 1 pt low.

Photos picker:

- iOS: a picker that goes away without an answer, or was never presented, no longer leaves every later pick failing with `already_active`. A pick cancelled while iOS is still opening the picker (over a second the first time) no longer leaves it on screen. The package now bundles its privacy manifest.
- Android: an activity that finishes ends the open pick; imports stop with their engine; decoders, extractors and half-written photos are always cleaned up. Every call to a photo provider has a time limit and can be cancelled, and running out of memory fails that pick instead of the app.

Keyboard and accessibility:

- **Behaviour change:** sliders, steppers, segmented controls and page controls are Tab stops with a focus ring, adjusted with the arrow keys.
- A screen reader hears "Tab 1 of 5" on the tab bar, a day's full date in calendars, and a list row's swipe actions. A toast with an action stays until it is used or dismissed while a screen reader is on.
- Tab bar labels grow with `labelMaxTextScale` only as far as they fit the bar. Sidebar rows grow with Dynamic Type.

Navigation, search and pickers:

- `GlassSearchController.activate()` focuses the field. Bars, toolbars and split view columns keep inside the side safe areas of a phone on its side.
- **Behaviour change:** a three-column `GlassSplitView` with `automatic` visibility leaves out the sidebar when the detail would be narrower than 320 pt (an iPad in portrait), as `GlassSplitViewVisibility.automatic` always said. Opened there, it moves the detail aside instead of squeezing it.
- A `sidebarAdaptable` tab bar with more tabs than fit scrolls. A minimized tab bar comes back when the tab changes.
- Time wheels follow the locale's 24-hour clock, colour fields accept Arabic and Persian digits, and a six-digit hex code keeps the opacity.
- `GlassMaterialBridge` keeps a reading direction set above it.

State, gestures and layout:

- Page, sheet, list, swipe row, disclosure, split view and badge content keeps its state when the widget around it changes form.
- `GlassRefresh` no longer throws on the next touch after its child swapped the list for something else (an empty state under a builder of its own), nor when a list reports a scroll before its first layout.
- A press that is cancelled, scrolled away or disabled midway no longer selects a tab, throws or leaves a button held down.
- Swipe actions run once, also when their row leaves midway, and rows close when their actions are removed. Only one row stays open.
- Material ripples show on rows inside `GlassScaffold`, `GlassForm` and `GlassSwipeActions`.
- A zoom transition popped after a rotation lands on its source, and a symbol drawn before shows without a fallback frame.
- Date pickers and calendars stay within their dates, follow a new selected value and show weekday names and Persian digits correctly. Steppers reach a maximum that is not a whole step away. Values outside the range, or NaN, no longer throw in sliders, gauges and progress views. Sliders and segmented controls end on the tapped value, and a scroll that starts on a segment picks nothing.
- Popovers, tips, context menus and Material menus open in the right place inside a nested navigator. Popovers stay above the keyboard, and a tip waits until its page is on top.
- Toasts: a second tap on the action does nothing, waiting Material toasts can be dismissed or replaced, and a Material toast with an action still closes by itself.

## 0.10.1

- `GlassRefresh`: the spinner stays on screen for as long as the finger is down. When `onRefresh` completed mid-pull (at once, for one that only adds a bloc event) the spinner vanished under the finger and pulling on started the refresh again. Now, as with SwiftUI's `.refreshable`, a pull refreshes once, the spinner keeps turning until the released content is back at its place, and grabbing the content before that is still the same refresh.
- The refresh spinner is measured spoke by spoke against iOS 26.4: the pull darkens the spokes one after the other to the full colour (they stopped at 58% of it), the refresh eases them into the turning spinner through half a turn, and the spinner shrinks away at the end instead of fading.

## 0.10.0

- **Breaking:** the barrel no longer exports `material_ui`'s `RangeValues`, which clashed with `flutter/material.dart`'s in apps that import both. Use the new `GlassRangeValues` (the same type) or import `material_ui` yourself.
- New `GlassMaterialBridge` for apps still on `package:flutter/material.dart` (`MaterialApp`, `GetMaterialApp`): put `builder: GlassMaterialBridge.builder` in the app once and the Material fallbacks, dialogs, pickers and sheets take the app's colour scheme, text theme, light or dark mode and locale, with no second theme or extra localization delegates. Under a `material_ui` app it does nothing. Material fallbacks now also work on a page with no `material_ui` `Material` above them. `flutter/material` widgets an app puts in the package's sheets, alerts and popovers (a `ListTile`, a `TextField`) find the `Material` they need, on both paths; before, they threw "No Material widget found".
- New `showGlassTextInputAlert` and `showGlassTextPrompt`: an alert with one or more text fields (placeholder, starting text, keyboard type, max length, several lines, formatters). Its confirm button stays greyed out until `canConfirm` accepts the input (by default, until every field has text), and it completes with what was typed. Material: an `AlertDialog` with text fields. The alert also moves above the keyboard.
- `GlassDialogAction.enabled`: a `ValueListenable<bool>` that greys an action out, for any alert or confirmation dialog, on both paths. `GlassDialogAction.value` with `showGlassValueAlert<T>` completes with the chosen action's value.
- New `showGlassTimePicker`: the hour and minute wheels (AM/PM in 12-hour locales) in a glass sheet, following `alwaysUse24HourFormat` unless `use24HourFormat` says otherwise, with a `minuteInterval`. Material: `showTimePicker`. It takes and returns the new `GlassTimeOfDay`, so apps on either Material library can use it.
- New `showGlassScrollableSheet`: its builder gets a `ScrollController` for the sheet's list. With the list at its top a drag down shrinks or closes the sheet, and a drag up grows it to its highest detent before the list scrolls. Material: a `DraggableScrollableSheet` snapping to the same detents.
- New `GlassToggleListTile`: a list row with a title, subtitle, leading icon and a `GlassToggle`; tapping anywhere on the row flips it. Material: `SwitchListTile`.
- New `GlassMenuButton.custom`: the menu opens from a child of your own (a speed chip), with `GlassMenuItem.checked` marking the current choice. Material: a `MenuAnchor` around the same child.
- `GlassProgressIndicator` (bar and ring) takes `trackColor`, `size` and `strokeWidth`, on both paths.
- `GlassSlider.label` shows a value bubble above the thumb while it is dragged (Material: the slider's value indicator), and `GlassSlider.compact` is a thin scrubber that fits a 24-point row.
- `GlassSegment.text` takes a plain string label.
- `GlassSearchField.onClear` is called when the clear button is tapped, apart from `onChanged('')`. On the Material path the field now shows a clear button when `onClear` is set.
- `GlassActivityIndicator.fit` sizes the spinner to a small parent box.
- Example app: `wirdi_gaps_demo.dart` shows every API above on one page, under a plain `flutter/material` app with the bridge. `docs/handover-wirdi-gaps.md` is the test plan.
- `showGlassToast` takes a navigator's context (`Get.context`, a navigator key's), as well as one under a page, and the new `showGlassToastOn(navigator, ...)` needs no context at all.

## 0.9.3

- The tab bar comparison video is re-recorded on the current build. SwiftUI's `TabView` and both Flutter modes, native and shader, now start and end together on press, tap and drag, in light and dark.
- The README has a new three-phone components demo: controls in light mode, an alert and a sheet in dark mode, and the tab bar turning into a toolbar.

## 0.9.2

- A new pub.dev showcase, in light and dark: three framed phones on a plain background. It is also the README's top image.
- The ControlGroup, glass dialog and page view images in the cookbook are retaken on plain backgrounds.

## 0.9.1

- The pub.dev screenshots and the README and cookbook images are now shown on calm, plain page backgrounds instead of busy photos, so the glass components themselves are what you see.
- Example app: the safe-area bar demo shows a plain list by default. The striped variant is kept only for the accuracy comparison against SwiftUI.

## 0.9.0

- New `GlassPageColor`: a page that paints its own background (a tinted page, a `GlassForm` on the grouped background) tells the scaffold's scroll edges, which now fade to that colour instead of the scaffold's. Before, a pale band showed under the navigation bar and above the tab bar over such pages. `GlassForm` reports its background itself; a page kept offstage with tickers off does not count.
- A floating native glass view that sits **on** shader glass (a glass button lifted over a `GlassTabBar`, a centre action straddling the bar) no longer paints an opaque grey rectangle across it on iOS 26. iOS moves the Flutter content covering a platform view into an overlay with no backdrop, where the bar's glass renders flat grey. 0.7.3 trimmed the native view's 24-pt overhang away from neighbouring shader glass, which clears a bar the view only reaches, not one it overlaps. Such a group now draws shader glass itself, which composites with its neighbour.
- New `GlassPasteButton`, SwiftUI's `PasteButton`: a glass "Paste" button that hands the clipboard's text to `onPaste`, disabled while the clipboard holds no text. A Material 3 button on the Material path. On iOS 16+, `systemControl: true` shows the system's `UIPasteControl` instead, which pastes without the "Allow Paste" prompt (iOS draws it opaque, not glass).
- New `GlassToggleButton`, SwiftUI's `Toggle` with `.toggleStyle(.button)`: a glass button that stays tinted while on, read as a toggle by assistive tech.
- New `GlassMultiDatePicker`, SwiftUI's `MultiDatePicker`, and `GlassCalendar.multiple`: a calendar where any set of separate days can be picked. On the Material path, deletable chips and a button that opens `showDatePicker`.
- Example app: `more_controls_demo.dart` shows the paste, toggle and multi-date controls.
- The package now declares web, macOS, Windows and Linux, so apps can depend on it there and pub.dev lists all six platforms. They use the Material 3 path, as Android does, with no native code; `pickGlassPhotos` and SF Symbol images stay iOS and Android only.
- New `GlassTextSelectionToolbar`: iOS 26's glass edit menu (Cut, Copy, Paste and the rest) over selected text, for a text field's or `SelectionArea`'s `contextMenuBuilder`. It sits above the selection, or below when there is no room, pages with chevrons when its items do not fit, keeps right-to-left order, and shows Flutter's `AdaptiveTextSelectionToolbar` on the Material path. Its geometry is in `TextSelectionToolbarMetrics` (estimated, not yet measured). Example: `example/lib/text_selection_demo.dart`.
- `GlassTextField`, `GlassTextEditor` and `GlassSearchField` now show `GlassTextSelectionToolbar` over selected text on the glass paths, in place of Flutter's pre-26 toolbar. Their new `contextMenuBuilder` replaces it; the Material path is unchanged.

## 0.8.0

- **Breaking:** the package now imports `package:material_ui` and `package:cupertino_ui` in place of the deprecated `package:flutter/material.dart` and `cupertino.dart`. It needs Flutter 3.47+ and Dart 3.13+. The new packages carry their own copies of `Theme`, `MaterialApp` and the rest, so an app still on `flutter/material.dart` sees none of its theme in the glass widgets: migrate the app with `dart fix --apply` and add `material_ui` (and `cupertino_ui` if used) to its dependencies.
- With `material_ui`'s default Android page transition (FadeForwards, which snapshots the pages), glass draws in place during the transition and returns to the shared layer once it settles.
- New `GlassBottomActionBar`: a sticky bottom bar for a page's main actions (checkout, save), built on `GlassSafeAreaBar`. Actions share the width after an optional `leading`, and glass buttons in it default to the large control size.
- Example app: Dart SDK constraint raised to `^3.14.0` (Flutter 3.50.1), lockfile refreshed.

## 0.7.3 (2026-11-19)

- Shader glass (a `GlassTabBar`) next to native glass (a floating `LiquidGlass` button) no longer turns grey on iOS 26. The native view's 24-pt overhang overlapped the bar. iOS then moved that part of the bar into an overlay with no backdrop. Native glass now trims its overhang on any side that would cover shader glass.

## 0.7.2 (2026-11-14)

- A `GlassBatch` built in the app's first frame (the tree `runApp` builds outside a frame) no longer calls `setState` during build. Before, it threw and then drew no batched glass on iOS 26.

## 0.7.1 (2026-11-14)

- Glass nested inside a `LiquidGlass`'s content (a `GlassButton` on a glass dialog card) now draws its own capsule and rim on iOS 26 instead of merging into the card and rendering feathered or bare. Inside an explicit `GlassGroup` it still joins the group.
- `GlassControlGroup` outside a bar draws SwiftUI's standalone capsule: 32 pt high, `systemFill` grey, white glyphs. It used to draw a 44-pt glass capsule. Inside a bar it stays glass.
- `GlassScrollEdgeStyle.hard`: the tint is 0.91 opacity and the blur sigma 4 pt, both measured from SwiftUI, so rows under the edge keep ~9% of their ink as on iOS 26. The native path still draws no blur.
- `GlassSystemColors.purple`, `.cyan`, `.teal` give the iOS 26 values in light and dark (#CB30E0/#DB34F2, #00C0E8/#3CD3FE, #00C3D0/#00D2E0). `CupertinoColors` still carries the iOS 18 ones.
- New `GlassSplitViewSidebarButton`: the sidebar toggle at SwiftUI's size (26-pt `sidebar.left`), with Hide/Show Sidebar semantics.
- `GlassSplitView`: beside the floating sidebar, the detail lays out 8.33 pt lower (`TabSidebarMetrics.splitDetailTopInset`), so its bar title lines up with SwiftUI's.

## 0.7.0 (2026-11-13)

- `showGlassAlert` / `showGlassConfirmationDialog`: `useRootNavigator`, true by default as `showDialog`'s. **Behaviour change:** the glass path now pushes on the root navigator (it used the nearest one), so an alert opened inside a nested navigator (a go_router `StatefulShellRoute` branch) covers a floating tab bar instead of sitting under it. Pass `false` for the old placement.
- Glass alerts: a long message scrolls at any text size, between the title and the buttons, so the buttons stay on screen (iPhone landscape at the default size used to clip them). Above text scale 1 the whole card still scrolls. `content:` stays outside the scrolling text.
- `showGlassAlert(messageSpan:)`: a rich message (`InlineSpan`, e.g. bold runs) in `message`'s place, drawn in the alert's message style and 20-pt spacing to the buttons; styles in the span merge over it. Material: `Text.rich`.
- `GlassDialogAction.tint`: colours an action's label (alerts, confirmation dialogs, action sheets), in place of the label colour or a destructive red. Material: the `TextButton` / list tile foreground.
- `GlassChip.trailing`: a widget after the label and subtitle (a badge, a chevron), before the delete button, in the chip's icon colour and text style. Material: ends the chip's label.
- `GlassGroup`: going over the 16-shape merge limit reports one error per group, not one per extra member per registration, and the message points to `GlassBatch` and `LiquidGlassThemeData.batchImplicitGroups` for sharing one native view without merging.
- `GlassSidebarList`: SwiftUI's `.listStyle(.sidebar)`, collapsible sections (`GlassSidebarSection`, disclosure chevron, spring, controlled or not) of icon rows (`GlassSidebarItem`, badge) with a selection. iPhone: inset-grouped platters measured from iOS 26.4 (`SidebarMetrics`); in a side-by-side `GlassSplitView` sidebar, rows on the glass with a rounded selection; at compact width a selection pushes the next column. RTL, dark, Reduce Motion; Material: `ListTile`s under expandable headers.
- `GlassPlainList` and `GlassPlainListSection`: SwiftUI's `.listStyle(.plain)`, full-width rows on systemBackground with a hairline under every row (16 pt in, 56 pt after a leading; measured `#E8E8E8` / `#2A2A2C`), 17-pt semibold headers that stick while their section scrolls, and `GlassSwipeActions` rows. Measured from iOS 26.4 (`PlainListMetrics`). RTL and dark mode. Material: `ListTile`s with dividers and pinned subheaders.
- `GlassContextMenu`: measured against SwiftUI's `.contextMenu` (iOS 26): the menu is 250 pt wide, the lifted item casts UIKit's soft shadow (29 % black, 20.5-pt blur, `ContextMenuMetrics.previewShadow`), and it stays 20 pt inside the safe area's top and bottom (`ContextMenuMetrics.safeMargin`). `GlassMenuPanel.width` is new. Oversized previews shrink to leave room for the overlapping menu.
- `GlassSplitView` uses a 320-pt default sidebar panel, measured on iPad. Custom widths still use `sidebarWidth`.
- `GlassDateWheel` keeps the measured 320-pt surface for date-only mode, with the date columns centered.
- `GlassDatePicker(style: graphical)`: the inline calendar now uses measured iOS 26.4 geometry (`GlassCalendar(inline: true)`): it fills its width with 44-pt rows and circles, 8-pt header insets, a 40-pt time row 5.33 pt under the last week. A selected day other than today takes a 12% blue circle and a blue number, as UIKit draws it.
- `GlassSplitView` (two columns, glass): the sidebar floats over a full-width detail whose leading safe area grows by the sidebar slot (animated, RTL-aware), ending 10 pt above the bottom edge, as SwiftUI's iPad split.
- Navigation bars: the inline title is centred when it fits, otherwise placed at the leading margin, as UIKit; bars pad by the left/right safe area. Large subtitles are 11 pt (`NavBarMetrics.largeSubtitleFontSize`, measured).
- Navigation bars: a lone trailing action is a 44-pt circle, as SwiftUI's, instead of a 51.5-pt cell.
- Navigation bars: separate pills, as SwiftUI's `ToolbarItemGroup` / `ToolbarSpacer(.fixed)`: a `GlassToolbarSpacer` in `actions` starts a new capsule 12 pt away (`NavBarMetrics.groupGap`). New `GlassBarItem(sharedBackground: false)` stands apart with no capsule, as `.sharedBackgroundVisibility(.hidden)`. Native and shader paths.
- Menus: `GlassMenuItem.section` (SwiftUI's `Section`, with an optional title and dividers between sections) and `GlassMenuItem.submenu` (a nested `Menu`: the menu recedes and the submenu's card shows over it, as iOS 26) in `GlassMenuButton`, `GlassMenuAnchor` and `GlassContextMenu`. Measured from SwiftUI (`MenuMetrics`: 1 pt dividers, 15 pt titles, chevrons). Gliding skips titles and dividers. Material: dividers, title labels and `SubmenuButton`; the context menu's popup lists a submenu's rows under its title.
- Menus: `GlassMenuItem.picker`, SwiftUI's `Picker` inside a `Menu`. `GlassPickerStyle.palette` draws a horizontal row of swatches in its own section, as iOS 26 does (measured, iOS 26.4: 17-pt glyphs 42.67 pt apart, the current one on an 8-pt rounded square); a choice shows its icon tinted with its colour, or a filled circle. Tap or glide to choose. `inline` is a section of checkmark rows; `menu` and `navigationLink` open a submenu. Material: a row of `IconButton`s; the context menu's popup lists the choices.
- `GlassMenuButton.placement` / `GlassMenuAnchor.placement` (`GlassMenuPlacement`): `corner` (default) opens over the button from its nearer corner, as SwiftUI's `Menu`; `centred` centres the menu on the button with its top 19 pt above the button's centre, as a menu-style `Picker`, kept 16 pt inside the screen's sides.
- Swipe actions: labels set their own text style, so they no longer fall back to yellow double-underlined text outside a Material or Cupertino app.
- Menus: no separator line under a palette's swatch row, as SwiftUI.
- `showGlassPopover`: plain text in the bubble is semibold, as SwiftUI's iPhone popover (the date picker's calendar and time wheel keep their own weights).
- `GlassContextMenu`: a card wider than the screen's margins is no longer shrunk below its own size when lifted; when the menu fits neither below nor above it, it keeps the lifted item's 20-pt distance from the safe area.
- `GlassMenuButton.primaryAction`: SwiftUI's `Menu(primaryAction:)`; a tap runs it and a long-press opens the menu, on both paths.
- `GlassForm`: SwiftUI's `Form`, a scrolling column of grouped sections on the grouped background, measured from iOS 26 (the first platter 42.33 pt below the safe top under a header, 35 pt between sections, 76 pt across a footer and a header). The keyboard replaces the bottom safe area. Material: 24-pt gaps on the surface colour.
- `GlassGroupBox`: SwiftUI's `GroupBox`, an 8-pt rounded platter with 16-pt padding and an optional label and icon; nested boxes alternate fills as SwiftUI's do. Material: a filled `Card`.
- Lists: a `GlassSwipeActions` row whose tile has a leading now insets its separator under the title, as a plain row with a leading does.
- `GlassPickerStyle.palette`: SwiftUI's `.pickerStyle(.palette)`, which iOS 26 draws outside a `Menu` as a segmented control (measured, iOS 26.4); `GlassPickerItem.icon` shows a glyph in place of the label. Material: `SegmentedButton`.
- `GlassDateRangePicker`: a range of days inline, as a capsule opening the range sheet or as the range calendar (`GlassDatePickerStyle.graphical`). Material: a button opening `showDateRangePicker`.
- `GlassDatePickerMode.hourAndMinute`: an alias of `time`, SwiftUI's name.
- `GlassTextEditor`: SwiftUI's `TextEditor`, a scrolling multi-line editor in a glass rounded rect (200 pt by default, or its parent's height) that pads itself above the keyboard. Material: a filled `TextField` that expands to its height.
- `GlassScrollIndicators` and `GlassScrollIndicatorVisibility`: SwiftUI's `.scrollIndicators(_:)`, a UIKit-style indicator that fades after scrolling (Material `Scrollbar` on Android). It stays 1.033 s after the content stops, measured on iOS 26.4 (was 0.5 s).
- `GlassInspector`: SwiftUI's `.inspector(isPresented:)`, a trailing column at regular width and a glass sheet (large detent) at compact width, moving between them on resize; RTL and a Material path.
- `GlassSafeAreaBar`: SwiftUI's `.safeAreaBar(edge:)`, a bar on any edge that insets the content's safe area, with the iOS 26 scroll edge effect under top and bottom bars; RTL-aware `start`/`end`.
- `GlassPageView` (and `.builder`): SwiftUI's `TabView` `.page` style, pages over a `GlassPageControl` kept in step, with `GlassPageIndexDisplayMode`.
- `GlassTextField`: `contentPadding` and `minHeight` (single- and multi-line) for host geometry such as a 52-pt composer or a 38-pt form row; `textDirection`, `textAlign` and `style` apply to the text only (the capsule follows the app's direction); `materialBuilder` wraps the Android `TextField`. `TextFieldMetrics` is exported.
- `GlassSearchField.materialBuilder` wraps the Android `SearchBar`; docs say the Android widgets are M3's `TextField` / `SearchBar`.
- `GlassMenuButton.materialStyle` styles the Android `IconButton`; `GlassMenuButton.compactMaterialStyle` fits 32-pt hosts.
- Sheets: `contentSurface` on `showGlassSheet`, `GlassSheetRoute` and `GlassSheet` makes the sheet opaque in that colour at every detent (the bottom sheet's background on Android); docs say a glass sheet samples the page.
- `GlassScrollEdge` is exported, with `edge` (`GlassScrollEdgePosition.top` / `.bottom`) and `color`.
- `Glass.materialSurface(color)` colours only the Material surface; `GlassSurface.colorOf` returns the resolved surface colour for contrast checks.

## 0.6.0 (2026-11-09)

- `GlassTransition` (SwiftUI's `glassEffectTransition`): `LiquidGlass(transition:)` and `.glassEffect(transition:)` choose how a glass in a `GlassGroup` appears and goes: `matchedGeometry` (default, morphs to/from its `glassId` neighbour), `materialize` (swells in place, with or without a `glassId`) or `identity` (no animation). Material: a short fade.
- Navigation bars: an icon-only `leading` button is now a 44-pt circle, as SwiftUI's lone bar button, instead of a 51.5-pt cell (`NavBarMetrics.loneItem`).
- Photos (Android): items import in parallel (3 copies, 1 video transcode, 2 photo re-encodes); `onItemReady` may arrive out of selection order, the final result stays in order. A mixed batch delivers its first photo without waiting for the videos ahead of it.
- Colour picker: the shared saved palette now persists on the web (`localStorage`) and desktop (a JSON file in the app's per-user data directory, namespaced by executable name). No new dependencies; corrupt data or unavailable storage falls back to the in-memory palette silently.
- Search (iOS): when `GlassSearchable` is dismissed, the field's end now holds for 1.5 frames after the row's jump and then springs, as SwiftUI's does, so it no longer reaches the close button a frame early (`SearchMetrics.hideFieldDelay`).
- `GlassKeyboardToolbar`: SwiftUI's keyboard toolbar (`ToolbarItemGroup(placement: .keyboard)`), glass capsules resting on the keyboard while a field inside it has focus; measured from SwiftUI (48 pt capsules, 16 pt insets). Material: a full-width surface bar on the keyboard.
- `GlassTipView` and `GlassPopoverTip`: TipKit's inline and popover tips (title, message, image, actions, close), shown once through a `GlassTipController` whose dismissal the app persists. RTL, dark mode, Reduce Motion and a Material path.
- Zoom transition: `pushGlassZoom` / `GlassZoomPageRoute` grow a page out of a `GlassZoomSource`, as SwiftUI's `.navigationTransition(.zoom)` does. It is fitted to an iOS 26.4 recording and supports drag-to-dismiss, Reduce Motion and Material fallbacks.

## 0.5.2 (2026-11-04)

- Docs: README and API docs cover the progress ring that cancels on tap, swiping the iOS picker away, Android's scaled-down H.264 conversion, and the lost re-tap right after the iOS picker's Cancel (a system limit).

## 0.5.1 (2026-11-04)

- Photos (Android): `compatibleFormat` scales a video down (keeping its aspect ratio, 2560/1920/1280 long edge) when the H.264 encoder refuses its size, so 4K HEVC converts instead of arriving with `conversionFailed`.

## 0.5.0 (2026-11-04)

- Photos: `GlassPhotoImportController` and `onProgress` give determinate progress and cancel for `pickGlassPhotos` and `GlassPhotosPicker`; tapping a busy picker cancels. `GlassPickedPhoto.index`, `GlassPickedPhotos.cancelled`.
- Photos: `pickGlassPhotos` sends `importChannel` in the `pickPhotos` args whenever `onItemReady`, `onProgress` or `controller` is set.
- Photos (Android): a codec call that stops responding is abandoned after 30 s and the original is delivered with `conversionFailed`; later items skip conversion.
- Photos (iOS): items import in parallel (3 loads, 1 video export, 2 photo re-encodes); `onItemReady` may arrive out of selection order.
- Photos (iOS): swiping the picker away now resolves the pick (empty result) instead of leaving it pending.
- Buttons: `GlassButton.loadingValue` and `onLoadingPressed`.

## 0.4.0 (2026-11-04)

Behaviour changes:

- System buttons highlight on primary pointer down instead of on tap
  recognition. Bordered and prominent buttons use 10/12/20 pt horizontal
  padding for small/regular/large groups; plain buttons keep a 17 pt label
  at every size.
- Custom (non-stock) `GlassTabBar`s on native glass draw their selected tab
  and unselected labels natively (`GlassContentGlyphs`), so their colours now
  follow the glass beneath.

- Custom tab bars on native glass: the selected tab's icon and label are now
  drawn by SwiftUI from the glass beneath them (new `GlassContentGlyphs`,
  sent to native glass as coverage masks), as iOS 26 tints its own bar. Over
  photos the selected tint's difference from the stock bar fell from 17.3
  to 1.7 (dark 16.3 → 0.8, greys 24.6 → 2.6). A held press no longer
  cancels about 30 ms in: the native lens kept its UIKit view only until the
  lens shadow shifted it, and recreating the view cancelled the touch.
  Added a custom-bar mode to the reference twin and `--custom` to the
  real-touch check. Unselected labels are now vibrant on native glass
  (`GlassContentGlyphs.vibrant`), taking the glass's chroma as iOS draws
  them: label difference from the stock bar over photos 9.8 → 3.1 (dark
  5.9 → 1.9). The reference twin's text page now sits where SwiftUI lays
  it (its rows were 1 pt low): text-scene difference 6.91 → 3.36.

- Native press: pressed native glass now takes on SwiftUI's press
  saturation (measured chroma gain 1.11 light, 1.16 dark, 1.05 clear) and
  refitted light. Re-recorded on iOS 26.4 with one crop for both materials,
  the in-shape press error fell from 2.39 to 1.34 (regular light), 3.74 to
  1.69 (regular dark), 4.71 to 2.12 (clear light) and 4.83 to 2.26 (clear
  dark), out of 255; growth and stretch stay within a point. Added
  `tool/native/score_press.py` and a reference test locking the fit.

- Native press, small shapes: shapes whose long side is under 112 pt now
  press like SwiftUI's small controls. They grow by a fixed 15.7 pt, frost
  toward a grey, hold the light 0.66 s past the release while the finger
  glow fades out, and release on a springier spring (response 0.40,
  damping 0.35). A 72 pt circle's press error fell from 7.69 to 1.36;
  light-mode shapes from 44 to 104 pt score 0.9 to 1.6, and the 44 pt dark
  and clear circles 1.9 and 2.3 (from 5.6 and 4.9). The frost has its own
  envelope: on within a frame or two of the touch and eased off over about
  14 frames after the release, without the spring's rebound.

- System button responsiveness: highlights now start on primary pointer down
  instead of waiting for tap recognition. In three warmed iOS 26.4 simulator
  takes the median rendered delay fell from 149 ms to 49 ms. Tap activation
  and scroll arbitration remain unchanged; secondary mouse buttons are ignored
  and an unrelated pointer ending cannot release the active highlight.

- System button layout: measured all five control sizes against SwiftUI.
  Bordered and prominent horizontal padding is now 10/12/20 points for
  small/regular/large groups. Plain buttons keep a 17-point body label at
  every control size, as SwiftUI does. Glass styles and explicit metrics
  scopes retain their existing sizing.

- System button presses: replace the uniform fade with measured, independent
  fill and label highlights for bordered, prominent, borderless and plain
  styles in both appearances. Dark bordered buttons brighten; borderless
  labels use their stronger native fade. Highlight changes are immediate once
  recognized and release follows a measured 420 ms curve. Disabling a held
  button clears its press state so it cannot reappear after re-enabling.

- System button styles: match SwiftUI's measured light/dark bordered fills
  and disabled labels. Untinted destructive bordered buttons now retain a
  neutral fill with red text; explicitly tinted fills use 18% in light mode
  and 25% in dark mode. Added two-background reference regression checks.

- Native checks: add a reusable iOS simulator test runner and a macOS CI job
  covering lifecycle/retheming/disposal, batching, system tab bars and Swift
  photo-cache filesystem behavior.

- Colour picker eyedropper: Android 16+ now captures full-size Flutter surfaces
  offset through untransformed native containers, including ancestor clipping
  and native overlay composition. Loupe sampling includes the nested offset.
  Resized or transformed surfaces keep the Flutter fallback.

## 0.3.0 (2026-10-29)

Behaviour changes:

- On iOS 26, a stock two-to-four-tab `GlassTabBar` now renders as the native
  UIKit bar. Pass `mode: GlassRenderMode.shader` to keep the Flutter bar.
- `clearGlassPickedPhotos()` now throws a `PlatformException`:
  `already_active` while a picker or import is running, `cleanup_failed` when
  the files cannot be deleted. Wrap launch-time cleanup in a try/catch.
- The shared saved-colour palette now persists across launches.

- Native tab bar: the Flutter bar keeps its state when a route entrance hands
  it to the native control, instead of rebuilding from scratch.

- Native tab bar: empty-string dot badges now use the complete system control
  on eligible stock bars. Verified 18-point dots, selection, count changes and
  badge removal with SF Symbols and bitmap icons in both appearances.

- Native tab bar: refreshes cached icon templates when fonts load or change,
  preventing a missing-font glyph from persisting after the real font arrives.
  Pending older images cannot overwrite the refreshed templates.

- Colour picker eyedropper: Android 16+ captures full-size direct Flutter
  surfaces positioned through layout, including clipped edges. The native
  surface offset is carried into loupe sampling, so picking a native overlay
  colour stays aligned after the surface moves. Resized surfaces retain their
  fallback after foreground checks exposed an unresolved rendering mismatch.

- Colour picker eyedropper: on Android 16+ (API 36+), captures full-size,
  untransformed Flutter surfaces above the app window and lower surfaces fully
  covered by native views. Uses the public composition order and rejects an
  order change during capture. Older Android versions retain their fallback
  when the order cannot be established. Pixel integration checks passed on
  API 37 and API 35.

- Photos picker: optional `onItemReady` on the widget and function delivers
  each copied/converted file before the full batch finishes. The final result
  remains unchanged. Already delivered files survive a later Android import
  failure; callback errors do not abort import, and disposed widgets are not
  notified. Older native plugins deliver callbacks with the final result.

- Photos picker: Android H.264 conversion detects 30 seconds without codec
  polling progress and falls back to the original video with `conversionFailed`.
  Partial output is discarded. Slow but progressing conversions have no total
  time limit; a blocking call inside a platform codec cannot be interrupted.

- Photos picker: failed Android import batches remove their own cache files
  while preserving earlier successful picks. Interrupted iOS copies remove
  partial destinations. Explicit cleanup reports `cleanup_failed` on deletion
  failure on both platforms and can be retried.

- Full-screen cover: optional drag dismissal has an independent
  `GlassFullScreenCoverDragConfiguration` for distance, fling speed,
  resistance and return spring. Existing defaults are preserved. Cancelled
  drags return to rest, upward movement is independent of event frequency,
  and a downward fling above the resting position cannot dismiss the cover.
  This remains an app-defined extension, disabled by default.

- Native tab bar: stock two-to-four-tab icon bars on iOS 26 can use
  the complete UIKit control, fixing native label vibrancy and bar-edge
  refraction during real presses and drags. Controlled selection, delayed
  replies, theme changes, route transitions and Flutter overlays are handled.
  Older Flutter SDKs and custom configurations retain the existing renderer.
  Bundled Cupertino and Material glyphs use cached monochrome templates,
  including selected artwork and directional mirroring; custom fonts and
  widgets retain Flutter rendering.

- Native glass: runtime appearance changes recreate the SwiftUI hosting
  controller with the final UIKit style before attachment. This fixes the
  regular photo capsule retaining its previous light appearance after a
  dark-mode switch. Simulator image comparisons and repeated appearance,
  geometry and disposal integration checks pass.

- Colour picker eyedropper: captures native glass and UIKit views on iOS,
  and ordinary Android window views on API 26+ with image/texture or
  opaque SurfaceView composition. The Flutter engine is matched through
  either its executor or its messenger, avoiding false capture rejection.
  Surface and window pixels are composed in their actual order; custom or
  above-window surfaces on older Android versions retain the Flutter fallback.
  Unsupported captures retain the Flutter fallback; stale
  dimensions, invalid image data and unavailable native plugins are rejected.
- Native interactive clear glass: separate measured press-light values
  reduce held-frame interior error 8.8% in light mode and 12.0% in dark
  mode on the iOS 26.4 reference simulator. Optical/geometry differences
  remain. `tool/native/fit_press_light.py` reproduces the fit and score.
- Android shader glass: `GlassScaffold` and anchored menus keep a shared
  layer inside their own subtree, including during page transitions.
  `GlassLayerScope` provides the same behavior for custom route builders.
  Returning to shared rendering releases the group's old shader filter.
- Colour picker: the shared saved palette now persists locally on iOS
  and Android, including deletions and alpha. App-controlled palettes
  keep their existing storage contract; missing plugins and unavailable
  stores fall back to the shared in-memory palette.
- Photos picker: the trigger shows loading until imported files are ready,
  ignores callbacks after disposal, and iOS imports one selection at a
  time to bound concurrent decoding/conversion. Android rejects a second
  picker session while files are still being copied. Failed HEIC/HEIF
  compatibility conversion now sets `conversionFailed`, as videos do.
  Cleanup rejects active imports instead of deleting their incoming files.

## 0.2.5 (2026-10-17)

- Colour picker eyedropper: the loupe is now UIColorPickerViewController's,
  measured on iOS 26.4: a 148-pt disk of the picked colour around a 5-pt
  ring, one 13.78-pt cell per captured pixel on a grid, the centre cell
  outlined, and a soft shadow (black 31%, blur 19). Ring, grid and outline
  are grey over light colours and white over darker ones (the switch lies
  between greys 212 and 233). It was a 120-pt estimate with 11 cells. The
  colour picker leaves Known limitations' "estimated".
- `GlassWheelPicker`: VoiceOver's increase and decrease now jump the row
  in one frame, as UIKit's do (`UIAccessibilityPickerComponent`'s
  increment on iOS 26.4, logged per display frame: the row moves within
  the next frame, nothing in between). They eased over 0.2 s before. The
  wheel picker leaves Known limitations.
- `GlassContextMenu`: the press before the lift follows UIKit's, measured
  from idb long presses on UIContextMenuInteraction. 0.24 s after
  touch-down the item eases up under the finger (to about 1.06), the
  press is held at 0.415 s (a release after that still opens the menu),
  and at 0.8 s the menu opens and the item lifts on from its pressed
  size. Released earlier, it rises on for 0.07 s, then settles back. It
  opened at Flutter's 0.5-s long press, from rest, before. SwiftUI's own
  `.contextMenu`, opened by idb's long press, matches the twin within a
  frame; the context menu leaves Known limitations.
- Pull to refresh: a scrollable that sets its own `BouncingScrollPhysics`
  under `GlassRefresh`, and `SliverGlassRefresh`'s `CustomScrollView`, now
  get UIScrollView's rubber band and bounce back too; they no longer need
  `GlassRefreshScrollPhysics` (about 35 pt more pull at 300 pt of travel).
- `GlassRefreshScrollPhysics`: a fling up from the pull runs the measured
  bounce spring at the fling's speed and, past the top, hands off to
  `BouncingScrollPhysics`' deceleration, as UIScrollView does (measured:
  two flicks carried 225 and 7 pt into SwiftUI's List, matched within
  1.1 pt rms). It switched to Flutter's whole simulation before, with a
  jump at the spring's starting speed. Pull to refresh leaves Known
  limitations.
- `GlassRefresh` no longer makes its scrollable replace its scroll position
  on every frame of a pull.
- Android shared glass layer: glass on a page pushed or covered with
  `ZoomPageTransitionsBuilder` (any `SnapshotWidget` ancestor) now zooms
  and fades with the page. While the transition snapshots the page, its
  glass draws group by group inside the snapshot; it stayed full-size and
  unfaded outside it before.
- Android shared glass layer: the same holds for a Zoom transition with
  `allowSnapshotting: false`, which moves the live page through its
  painter; the glass draws in place while the route animates.
- `GlassSearchable`: as the close button hides, it holds the row's end
  while the field's end springs over it, and its glass merges into the
  field's (one glass group, as SwiftUI's container), shrinking about its
  centre as it goes, while its glyph blurs out over about 7 frames as
  SwiftUI's does. Its glass vanished at the start of the hide before.
  Checked against SwiftUI frame by frame (iOS 26.4 simulator, row-tracked
  error of the button region 1.6-2.0 of 255, from 2.1-2.3 with a flat
  fade).
- `GlassOverlayContent`: content an app lays over glass from outside the
  glass's group (a Stack sibling, a badge) stays above the glass on
  Android's shared layer, where it drew beneath it; elsewhere it paints in
  place.
- Shader glass: each shape is frosted to its own blur. A pass (a group, or
  a stratum of the Android shared layer) blurs at its members' smallest
  sigma and the shader adds the rest to the shapes that want more (12-32
  taps), where all of them took the largest before: small and clear glass
  next to a large regular card no longer frosts like the card. Against
  drawing each group alone, the Android probe's mean error fell from 4.5
  to 0.5 (photo) and 2.7 to 0.5 (text) of 255.
- Shader mode (iOS and the Android shared layer): pressed interactive
  glass lights up as SwiftUI's does. It now adds white over the whole
  pressed shape (`GlassVariantConstants.pressLift`), not only the glow
  under the finger, and both come on at the touch and go off 0.33 s after
  the release, as native mode's, instead of following the press spring.
  In-shape error against SwiftUI over a press: 8.1 -> 1.5 light,
  10.1 -> 2.1 dark (of 255).

## 0.2.4 (2026-10-17)

- `GlassSearchable`: the close button's shadow is no longer cut to a box
  as it appears and hides (a tint showed along its top and end edges).
- Android shared glass layer: a rounded, superellipse, oval, path or
  `PhysicalModel` clip around glass now clips the glass and its content to
  that shape, not to its bounding rectangle.
- `GlassColorPicker`: a long press on a saved colour opens the context
  menu with Delete, as UIKit does, instead of removing it at once
  (`deleteColorLabel` names the item).
- `GlassColorPicker`: the sheet's grid is UIKit's size, 14.33 pt in and
  357.33 x 296 on an iPhone 17 Pro (was 2 pt narrower with square cells).
- `GlassDatePicker` (compact, date and time): the capsules sit 4 pt apart,
  as SwiftUI's (measured; was 8).
- `GlassSearchable(placement: navigationBar)`: laid out as SwiftUI's
  active `.navigationBarDrawer` search (measured): a 44-pt field and close
  button 8 pt under the safe area and 16 pt from the sides, the scope bar
  10 pt under the field, the content 8 pt under the field or 10 pt under
  the scopes (was the bottom field's 48-pt sizes, 12 pt in).
- `GlassContextMenu`: the page behind the menu is dimmed but no longer
  blurred, as UIKit's (measured over sharp stripes: edges stay sharp).
  It also saves a full-screen backdrop filter.
- `GlassContextMenu` opens and closes with UIKit's motion, fitted from
  60 fps recordings: the dim leads, the item lifts on a critically damped
  spring, the menu grows from nothing at its edge by the item with a 2%
  overshoot; closing, the menu is gone in three frames and the item
  settles back (was a 300 ms ease with the menu from half size).
- `GlassColorPicker`: the sheet's colours are UIKit's, measured in light
  and dark: the "+" stays light grey in dark mode, the dark fields are
  #1C1C1E, the dark separator is a faint white line, the checkerboard's
  other cells are clear, and the selection ring is 2.33 pt (dark in dark
  mode). These were estimated before.
- Native mode: pressed interactive glass lights up as SwiftUI's does, with
  white over the whole shape and a glow under the finger. The light comes
  on at the touch and goes off 0.33 s after the release (measured). It
  was missing: Flutter keeps the touches, so SwiftUI never saw the press.
- `GlassRefreshScrollPhysics`: a pull released short of the refresh
  bounces back as UIScrollView's, fitted from 60 fps recordings
  (critically damped, already moving at release; rms 0.9 pt). It was
  Flutter's bouncing simulation, 8 pt rms off and slower to start.
- Android, iOS look (shader glass): a glass sheet's content (and its
  opaque surface) draws over the sheet's glass again instead of blurred
  beneath it. Affects `showGlassSheet`, `GlassColorPicker` and the date
  pickers.

## 0.2.3 (2026-10-15)

- `SliverGlassNavigationBar.materialBuilder`: wrap or replace the
  Material path's sliver (it receives the default `SliverAppBar.large`;
  the result must be a sliver). Also applies inside
  `GlassLargeTitleScrollView`. Ignored on glass.
- `showGlassDateRangePicker` returns a `DateTimeRange?`: on the glass path
  the `showGlassDatePicker` sheet with a range calendar (first tap the
  start, second the end, a tap before the start begins again; blue end
  circles and a lighter band wrapping per week row; Done disabled until
  both ends are picked), on Material `showDateRangePicker`. The calendar
  is public as `GlassCalendar.range`; in-range days read as selected.

## 0.2.2 (2026-10-15)

- `LiquidGlassThemeData.supportLiquidGlassOnAndroid` (default false): one
  switch for the iOS look on Android. `auto` then draws the shader glass
  there (the frosted blur where `ImageFilter.isShaderFilterSupported` is
  false) instead of Material 3; iOS and other platforms are unchanged, and
  a widget's `mode:` or a non-`auto` `defaultMode` still wins.
  `AdaptiveLiquidGlass.initialize(supportLiquidGlassOnAndroid: true)`
  preloads the shaders; without it they load on first use (a plain blur
  for the first frame or two). `androidShaderBudget` applies. The example
  app has an "iOS glass" toggle on Android (`--dart-define=ANDROID_GLASS=true`).
- Android, `GlassRenderMode.shader`: all shader glass of a route draws
  through one shared layer (one backdrop capture, one blur per stratum of
  overlapping glass, up to 24 shapes per pass), with each group's content
  composited after its glass. Under Impeller each shader backdrop costs
  about 110-200 MB of GPU memory whatever its size, and the example
  Gallery (10+ groups) reached 1.1-3.9 GB and was killed by lmkd; it now
  peaks about 0.9 GB over idle with every group shader glass. Limits:
  non-glass content painted after a group and overlapping its glass draws
  beneath it, groups of one stratum share the largest blur, clips around
  glass are rectangular, and menus draw their glass group by group. iOS, Material and native glass are
  unchanged.
- `GlassTabBar` over shader glass: the vibrant labels, tint and selected
  pill no longer vanish when a scroll view or a route transition moves the
  bar. The vibrancy shader finds the glyphs at the screen position of the
  last paint, and moving the bar did not repaint them; the blend now
  repaints (with the same glyph image) when an enclosing scroll position
  or the route animates. This, not the shared layer, was why vibrancy
  looked broken there: on the shared layer it is now on, and the bar
  matches the per-group path (mean difference 0.0 over the bar on the
  vibrancy probe and over a photo, 0.07 on the Gallery's two bars after
  scrolling). Cost: about 100 MB more host graphics memory on average
  over the emulator Gallery run (peaks within run-to-run noise).
- `LiquidGlassThemeData.androidShaderBudget` (new; default null = no cap)
  caps the shader glass groups drawn group by group on Android (outside
  the shared layer); the rest draw the frosted blur fallback.
- Android (Impeller, OpenGL ES): fixed a raster-thread crash at launch
  with a shader-mode `GlassTabBar`. Its vibrant labels rasterise a glyph
  image (`toImageSync`), and a snapshot taken before the first frame
  reaches the screen makes Impeller build a throwaway surface, which
  crashes on GLES (Flutter 3.47). The labels now stay flat until the first
  frame is rasterised, and the `GlassBackdropSource` luminance sampler
  skips its readback until then and while the app is in the background.
- Measured against SwiftUI / UIKit on iOS 26.4 (TODO item 6):
  - `GlassRefresh`: the refresh starts under the finger once the list is
    pulled 173 pt (or the finger travels 315 pt past the top), as
    `.refreshable` does; it armed at 65 pt and fired on release. The
    spinner is 30 pt with no glass disk behind it and does not scale; its
    spokes fade in with the pull (was a 36-pt disk and a 20-pt spinner).
    `SliverGlassRefresh` uses the same 173-pt threshold.
  - `GlassRefresh` gives a scrollable that inherits bouncing physics
    UIScrollView's rubber band under the pull: for 50-300 pt of finger
    travel the content moves 36-165 pt (UIKit 40-168; was 25-133). New
    `GlassRefreshScrollPhysics` for scrollables that set their own physics
    and for `SliverGlassRefresh`. Clamping platforms keep theirs.
  - The refresh spinner's dark-mode spokes are measured: #888893 (was an
    estimated #AEAEB2), the head spoke matching UIKit's on black exactly.
  - `GlassSearchable`: the close button's reveal is fitted to SwiftUI's
    (three recordings, rms 1.95 pt): the field narrows over the first 13%
    of the spring (was 50%), the button grows from 0.32 (0.28) on a
    0.53 / 0.69 spring (was the sheet's 0.4 / 0.86) and overshoots
    slightly before settling. Its hide is fitted too (three recordings,
    rms 1.85 pt): the row jumps to the idle insets at once, the button
    fades within ~4 frames and the field springs over its room on a
    0.26 / 0.56 spring, ~7 pt past its rest and back (was the reveal's
    spring run backwards; 23 pt rms from SwiftUI's curve, now 5).
  - `GlassColorPicker`'s sheet is laid out as UIColorPickerViewController:
    600 pt, floating, no grabber; the row's label as title and a close
    button; a Grid / Spectrum / Sliders segmented control; red, green and
    blue capsule sliders with value fields and an sRGB hex field; an
    opacity slider with its percentage; the current colour under a
    separator. New `slidersLabel` and `closeLabel`; `hexLabel` defaults
    to 'sRGB Hex Color #'. `GlassColorPickerPanel` gains `title`,
    `onClose` and per-channel labels.
  - `GlassColorPicker`'s sheet, second pass against
    UIColorPickerViewController: it floats 8 pt in from the screen's
    sides (was 4.7), so the grid is 296 pt as UIKit's (was ~303); the
    segmented control is 30.67 pt (was 32). New: the saved colours row
    (29-pt circles 46.07 apart and a "+" that saves the current colour; a
    tap picks one, a long press removes it), kept in memory and shared
    between pickers, or the app's own through `savedColors` /
    `onSavedColorsChanged`; UIKit's Spectrum map (hue down the page,
    white to hue to black across it, its measured curves; was a
    saturation-value square and hue bar, mean |diff| 100 -> 1.1 of 255);
    an eyedropper that hides the sheet, shows a loupe over the app and
    picks the pixel under it (`supportsEyedropper`, `eyedropperLabel`;
    the app's own drawing only). New labels `savedColorLabel`,
    `addColorLabel`.
- Sheets: every partial detent floats 8 pt in from the screen's sides,
  whatever its height, as SwiftUI's `.height(300)` to `.height(765)` do
  (measured); only a detent within ~31 pt of large runs edge to edge.
  Taller detents used to widen toward the edges past the medium height.
- `GlassSegmentedControl`: `trackHeight` (default SwiftUI's 32); the
  track is iOS's translucent tertiary fill, so it shows on grey surfaces
  such as the colour sheet (same colour as before over white and black).

- Usability pass ahead of 1.0 (audit in
  `docs/superpowers/notes/usability-audit.md`):
  - `AdaptiveLiquidGlass.initialize()` initialises the Flutter binding
    itself; `main()` no longer needs `WidgetsFlutterBinding.ensureInitialized()`.
  - `tint` is the accent colour's name on every control, as SwiftUI's
    `.tint`: `GlassToggle`, `GlassSlider` and `GlassRangeSlider` (was
    `activeColor`), `GlassProgressIndicator` and `GlassPicker` (was
    `color`), `GlassChip` and `GlassTabBar` (was `selectedColor`). The old
    names still work, deprecated until 1.0.
  - `LiquidGlass.precache()` is deprecated: `AdaptiveLiquidGlass.initialize()`
    is the one setup call (pass `mode: GlassRenderMode.shader` to preload
    off iOS too).
  - `GlassMenuButton`'s `icon` and `semanticLabel` default to the ellipsis
    "More" button; `showGlassAlert`'s `actions` default to one OK button
    (localised), as SwiftUI's `.alert`.
  - No longer exported: `DatePickerMetrics`, `DatePickerWheelMetrics` and
    `WheelPickerMetrics`, the measured constants the widgets use (no public
    API takes them), and `pressableGlass`, a helper documented as internal.
  - README: Getting started is one import, one optional setup call and one
    example; the "Which widget?" table gains the components it missed
    (`GlassLabel`, `GlassLink`, `GlassShareLink`, `GlassColorPicker`,
    `GlassRefresh`, `SliverGlassRefresh`, `GlassSymbol`).

- Photos picker: picked videos report their upright `width` and `height`
  and a new `GlassPickedPhoto.duration` (both platforms); Android photo
  sizes now account for EXIF rotation.
- `GlassPhotosPicker` and `pickGlassPhotos` take `maxWidth`, `maxHeight`
  and `imageQuality` to downscale or re-encode photos, and
  `compatibleFormat` for JPEG instead of HEIC (and, on iOS, H.264 instead
  of HEVC videos). Defaults keep the original files.
- Photos picker `compatibleFormat` now transcodes HEVC videos to H.264
  on Android too (platform `MediaCodec`/`MediaMuxer`, no new dependency;
  audio copied, rotation kept). A video whose conversion fails (either
  platform) arrives unconverted with the new
  `GlassPickedPhoto.conversionFailed` set, instead of silently.
- `pickGlassPhotos` returns `GlassPickedPhotos`, still a
  `List<GlassPickedPhoto>`, with `droppedCount`: items chosen beyond
  `maxSelection` in the Android document-picker fallback, which cannot
  enforce the limit. `GlassPhotosPicker.onPicked` receives it too.
- `clearGlassPickedPhotos()` deletes the picker's copies (the
  `adaptive_liquid_glass_picker` folder in the temporary or cache
  directory).
- `GlassRefresh`: the content stays held down by the spinner's room
  while `onRefresh` runs, as SwiftUI's `.refreshable` holds its list, and
  returns on the measured snap-back spring once it completes. The release
  eases into the hold on a spring fitted to iOS (response 0.30, damping
  1.43) instead of bouncing to the top; content scrolled into while
  refreshing carries the spinner up with it. Against SwiftUI on iOS 26.4:
  hold 60.0 vs 60.3 pt, spinner centre 30 pt below the list's top inset
  (90.5 vs 92 pt on screen), snap-back fit 0.445 / 0.79 vs 0.486 / 0.76.
- `GlassRefresh.edgeOffset`: where the indicator's room starts; defaults
  to the top media padding, as `UIRefreshControl` sits below the scroll
  view's top inset (it sat at the very top, under a status or nav bar).
- README: dropped the known limitation that shader-drawn tab labels
  (vibrancy) sample the backdrop upside down on Android's OpenGL ES
  backend. Checked on an Android emulator (Impeller, OpenGL ES, Flutter
  3.47): each label pixel follows the glass right behind it; the shader
  flips only on engines before 3.46, like the glass shader. A test now
  keeps every backdrop shader on that guard.
- `example/lib/vibrancy_flip_probe.dart`: the tab bar over a red page
  with a blue band behind the labels, to check the orientation by eye.
- Internal: one class per file across `lib/` (private helpers as `part`
  files), colour literals and stray `CupertinoColors` uses routed through
  `GlassColors` (convention documented there), and the frozen
  `GlassConstants.standard` data in its own file. No behaviour or public
  API change.
- `showGlassSheet`: `isScrollControlled` (Material; null derives it as
  before), `enableDrag` (apart from `isDismissible`'s barrier tap) and
  `maxHeightFactor`, which caps the whole sheet, grabber and inset
  included.
- `showGlassAlert`: `content`, `icon`, `barrierDismissible` (null keeps
  each path's default) and `actionOrder` (`GlassAlertActionOrder`).
- `GlassDialogAction.subtitle`: a secondary second line on alerts,
  confirmation dialogs and action sheets, read with the label. Each glass
  dialog button is now its own semantics node.
- `GlassMenuItem.color` tints an item's label and icon on both paths; a
  disabled or destructive item keeps its own colour.
- `GlassButton.foregroundColor` sets the label and icon colour on every
  path and style; a disabled button keeps its dimmed look.
- `GlassButton.cornerRadius` sets a `GlassButtonShape.roundedRect`
  button's radius on both paths (other shapes ignore it).
- `GlassChip.subtitle`: secondary text after the label (a count, say),
  read with it; the chip stays 32 pt tall.
- `LiquidGlass.minSize`: the glass grows to at least this size with its
  child centred (a 44 pt circle around a 16 pt icon, no padding sums).
- `GlassListSection.backgroundColor` and `separatorColor` replace the
  platter and hairline colours (the card and dividers on Material).
- `GlassTabBar.labelMaxTextScale` caps the tab labels' text scale (the
  floating bar still pins it at 1 by default).

- `showGlassDatePicker(context:, ...)` returns a `Future<DateTime?>`: a
  glass sheet with the calendar (picking a day confirms) or the wheels (a
  checkmark confirms); dismissing returns null. On Material it is
  `showDatePicker`.
- `firstDayOfWeek` on `GlassCalendar`, `GlassDatePicker` and
  `showGlassDatePicker` (0 = Sunday to 6 = Saturday; null follows the
  locale). On Material the locale decides.
- `GlassNavigationBar.materialBuilder`: return your own
  `PreferredSizeWidget` on the Material path (it receives the default
  `AppBar`); its `preferredSize` sizes the `Scaffold` / `GlassScaffold`
  slot. The Material bar is now tested to take every `AppBarTheme` style.
- `GlassAdaptive.pathOf(context)` and `GlassAdaptive.usesGlass(context)`
  tell function-style code which path the package would render
  (`GlassEffectivePath`), using the same resolver as every widget.
- `GlassSwipeActions.groupTag`: opening a row closes only open rows with
  the same tag; `GlassSwipeActions.closeGroup(tag)`. `closeAll()` closes
  every group.
- Fixed: `GlassEmptyState`'s title and description keep the app's font
  family on the glass path.

- `GlassBatch`: ungrouped glass below it (chips, list rows, sheet
  content) shares one native iOS 26 view instead of one each; on the
  simulator 29 chips need 1 view instead of 29 (first show 0.3 s instead
  of 1.6-2.2 s, debug). Glass a shared view would draw differently (over
  painted or overlapping content, partly clipped, rotated, in an overlay
  or another scroll view) keeps its own view.
- `LiquidGlassThemeData.batchImplicitGroups` (default false): `GlassSheet`
  content and `GlassScaffold` bodies batch their ungrouped glass
  automatically, and native `GlassGroup`s take more than 16 members.
  Scrolled content needs its own `GlassBatch`.

## 0.2.1 (2026-10-14)

- Debug builds print a one-time warning when more than 8 native glass
  views are alive at once: a `LiquidGlass` outside any `GlassGroup` hosts
  its own native view on iOS 26. The README says to wrap repeated glass in
  one `GlassGroup`.

## 0.2.0 (2026-10-14)

- `GlassTabBar`, native mode: SwiftUI draws the selected pill inside the
  glass, shifting it by a fixed amount as iOS does, so a photo keeps its
  colour beneath (pill error vs SwiftUI's `TabView`: plain 17 / 33 -> 0,
  photo 8.7 / 10.4 -> 5.6 / 3.4, light / dark). The lens leads the finger
  and its tap travel by UIKit's frame of latency (drag centre 199 -> 208
  pt, iOS 208; tap error 18.5 -> 5.3 pt), stays mounted so a press shows
  it on iOS's frame, darkens its overhang past the bar, shows the bar's
  edge 3.3 pt in as iOS's squeezes it, and rims bright in dark mode
  (held-lens error 2.51 / 6.52 -> 2.01 / 4.70).
- `GlassTabBar`, shader mode: the dark lens's overhang stays near black
  (it read blue); the light lens's shadow is soft beside it; the held lens
  shows the bar's edge 3.3 pt in, as iOS's (held-lens error 3.52 / 5.64
  -> 2.46 / 5.17). The bar's glass follows iOS's tone over photos and
  text (ambient lift), the light lens fringes in rainbow colours, and the
  lens refracts only the bar (no page text in its bands).
- README: `GlassTabBar` recorded beside SwiftUI's `TabView`.
- `package:adaptive_liquid_glass/glass_testing.dart`: `GlassTesting.setUp`
  pins the platform, iOS version and fallbacks for an app's widget tests
  and stops the shaders loading; `GlassTesting.reset` restores the
  defaults. README: Testing your app.
- `GlassSwipeActions` matches SwiftUI's motion, measured frame by frame
  (`tool/fidelity/record_swipe_motion.sh`): actions grow in place as the
  row uncovers them, trailing a fast drag; past rest the inner ones keep
  to the row and fade while the outermost stretches, and past the
  full-swipe point (now 0.62 of the width) a fast swipe takes the row,
  while a slow pull there only opens it. Actions bounce slightly as they
  reach full size. Rows from 90 pt get 50-pt circles centred with their
  labels. The platter fades on its own clock (no grey dip in light
  mode), the row's spring no longer overshoots, and compact capsules are
  SwiftUI's width.
- `GlassSwipeAction.destructive`: red by default; its full swipe hides
  the row, collapses it, then runs `onPressed`.
- Material path: `GlassNavigationBar` is as tall as the app's
  `AppBarTheme.toolbarHeight` in a `Scaffold` or `GlassScaffold` (it was
  squeezed to the glass bar's 46.33).
- Glass routes (sheets, popovers, dialogs, full-screen covers, context
  menus) put a transparent `Material` under their content, so a
  `ListTile` or `TextField` works there.
- `GlassSheetDetent.contentHeight(h)`: the sheet's content is exactly `h`
  tall; the grabber and bottom inset are added on top.
- Material path: tinted glass keeps the tint as given instead of a pastel
  `primaryContainer` seeded from it, with black or white labels for
  contrast; tinted prominent buttons label for contrast too.
- Swipe actions: `GlassSwipeAction.confirm` asks before the action runs
  (false closes the row and skips it); `GlassSwipeActions.fullSwipeThreshold`
  sets the full-swipe point (0.6 of the width by default);
  `GlassSwipeActions.closeAll()` closes the open row.
- `showGlassToast(replace: true)`: the new toast takes over at once; the
  shown one leaves and those waiting are dropped (on the Material path,
  the messenger's snackbars are cleared).
- `GlassTextField.password`: the Material eye button reads its show /
  hide label to assistive tech (it was a tooltip only), and the glass
  one reports its enabled state, so both paths read the same.
- Material `GlassChip`s are 32 tall, as the glass chip: compact, without
  the padded tap target.
- `GlassSegmentedControl.height`: the control is this tall on both
  paths; the Material `SegmentedButton` is compact without the padded
  tap target, so a fixed-extent header fits either.
- Segmented control labels, toasts and glass pages keep the inherited
  font family (an app's custom font) instead of falling back to the
  default.
- Every animated control (toggle, slider, segmented control, refresh,
  tab bar and sidebar, progress, toast, swipe actions, search, sheet,
  full-screen cover) creates its animation controllers in `initState`;
  a lazy one first read in `dispose` threw on Flutter before 3.47.
- `GlassSegmentedControl`: a pick the parent rejects (keeps `selected`)
  springs the thumb back to the selected segment.
- `GlassActivityIndicator.semanticLabel` defaults to none, not the
  English 'Loading'; pass a label in the app's language.
- Shader glass on Android (`GlassRenderMode.shader`, Impeller on OpenGL
  ES): glass sampled the backdrop upside down and drew flat grey away
  from the screen's middle. `liquid_glass.frag` and
  `tab_lens_content.frag` now flip only on engines that still store GLES
  targets bottom-up, as `progressive_blur.frag` does.
- Glass navigation bars (`GlassNavigationBar`, `SliverGlassNavigationBar`)
  set the status bar glyphs to match the page (dark on light), as iOS's
  do; on Android they kept the previous route's style.
- README: the iOS look on Android, and its known limitations.
- `GlassButtonStyle` gains SwiftUI's styles without glass: `bordered`
  (grey fill, or the tint at 15% / 20% dark, accent label),
  `borderedProminent` (solid accent fill, white label), `borderless`
  (accent label) and `plain` (primary label colour). They support
  `GlassButton.icon`, roles (destructive is red), sizes, shapes, loading,
  and iOS's grey disabled state, and dim while pressed. On Android they
  map to `FilledButton.tonal`, `FilledButton` and `TextButton`. Fills and
  press dimming are estimated, not measured.
- `GlassTabBar` over shader glass: untinted labels are vibrant, as iOS
  26.4's (each glyph pixel takes the hue of the glass behind it and a
  lightness fitted per pixel; `tab_vibrancy.frag`); the selected tint
  follows the glass by half, and the selected pill darkens the glass
  more where it is darker, as iOS's do.
- New `GlassTabBar.style` (`GlassTabBarStyle.sidebarAdaptable`): on an
  iPad the bar floats at the top as text tabs with a sidebar button and an
  overlay sidebar, as iOS 26.4's `.sidebarAdaptable` (measured on iPad Pro
  11-inch; top bar within ~3.5 mean levels, open sidebar ~0.5).
- `GlassScaffold`: with the tab bar minimized, the bottom accessory moves
  beside the circle, as iOS 26.4 does.
- New `GlassTabBar.minimizeBehavior` (`GlassTabBarMinimizeBehavior`):
  `.onScrollDown` shrinks the bar into a 48 pt circle holding the
  selected tab after ~75 pt of scrolling down, and expands it within
  ~15 pt of the top or on a tap, as iOS 26.4's `TabView` does (measured).
  Default `.automatic` (never on iPhone) keeps today's bar.
- `GlassScaffold`: a scrolling body fades into the page colour behind the
  tab bar, iOS 26's scroll edge under a tab bar (text ink within ~10
  levels of SwiftUI's).
- New `GlassTabBarItem.symbol(name, fallback:, label:)` and `GlassSymbol`:
  SF Symbols drawn by iOS at run time (never bundled), in the icon
  colour, at `TabView`'s size (18 pt, medium, large scale) and position;
  the fallback `IconData` elsewhere. Against SwiftUI's `TabView` (white
  page, idle): icon region |diff| 4.8 -> 0.8, bar 1.2 -> 0.5.
- `GlassTabBar`: a held lens is 2.7 pt narrower (iOS's outline, within
  1 px), and on arriving at a held tab it settles to its resting size
  and lifts again without vanishing (it went invisible for ~6 frames),
  as iOS 26's does.
- `GlassTabBar` (light, native): the lens is tinted to iOS's grey (247
  over the white bar, was 255) and casts a soft shadow below it, as
  SwiftUI's `TabView` lens does.
- `GlassTabBar` (light, shader): the lens is light-grey glass with a soft
  shadow below it and a neutral rim, as iOS 26's (was near-invisible with
  a teal rim). New `GlassVariantConstants.shadowOffsetY` moves a shadow
  down. Against SwiftUI's `TabView` (tabbar_light.py, 0-10 / 10-60): tap
  5.9 / 1.4 -> 5.2 / 1.3, press 4.2 / 3.5 -> 5.2 / 2.4, drag 5.0 / 8.1 ->
  5.0 / 5.4.
- `GlassTabBar`: the dragged lens follows the finger faster (spring
  response 0.25, was 0.35), keeping within ~3 pt of iOS 26's lens
  instead of ~12 pt behind.
- `GlassTabBar` (dark): the shader lens rim splits colour by side (cool
  left, warm right) as iOS's does; the lens keeps black at 3 and the
  resting bar at 20 under it; a drag keeps the held light ~300 ms before
  softening it. Lens fill error per frame vs SwiftUI's `TabView`
  (tabbar_fill.py, max): drag native 11 -> 4.5, shader 7.3 -> 5.8;
  press shader overhang 8 -> 3.
- `GlassTabBar`: the tabs grow with the bar around a held or dragged
  lens, as iOS 26's do (Home and Settings move out about 4 pt). Against
  SwiftUI's `TabView` (dark, frames 0-10 / 10-60): press shader 6.2 /
  5.8 -> 5.1 / 4.4, native 7.6 / 6.3 -> 6.3 / 4.2; drag shader 5.6 / 7.6
  -> 4.6 / 5.2, native 6.6 / 7.7 -> 6.3 / 6.3.
- `GlassTabBar`, native mode: the bar now lights up around a held or
  dragged lens as iOS's does (the glow shader mode already drew), and in
  dark mode the dragged lens is dimmed a little. Against SwiftUI's
  `TabView`: drag mean |diff| 7.0 / 9.1 -> 6.4 / 8.2 (frames 0-10 /
  10-60), press 10-60 7.6 -> 6.3. The native lens no longer smears the
  tinted tabs under it into a blue halo.
- `GlassTabBar`: a quick tap's travelling lens looks closer to iOS 26's.
  The tabs under it magnify on their own spring from touch-down
  (`TabBarMetrics.magnify`), up to about 1.14 for a tap instead of 1.2
  at once. The lens stays up a little longer (`tapHold` 130 -> 165 ms)
  and lifts a little less (`tapLift`), so its height follows iOS's frame
  by frame. In shader mode, dark, the lens rim is a thin neutral grey
  (about 83 grey levels, as iOS's) instead of a bright teal ring, and the
  tinted tabs bend less at the lens's ends. Shader tap frames 0-10 mean
  |diff| against SwiftUI's `TabView`: 5.2 -> 3.7.
- `GlassSlider`: `axis: Axis.vertical` stands it up, minimum at the
  bottom, as a rotated SwiftUI `Slider` (Control Center style); the
  thumb, press growth, divisions, haptics and semantics follow
  (VoiceOver's increase moves it up). Material: a turned `Slider`.
- New `GlassRangeSlider`: two glass thumbs choosing a `RangeValues`, the
  track filled between them. SwiftUI has no range slider; geometry and
  colours follow its single slider. Thumbs never cross, a touch takes
  the nearest one (on overlapping thumbs the drag direction picks),
  `divisions` snap with haptics, each thumb is its own semantics slider,
  and `axis` makes it vertical. Material: `RangeSlider`.
- New: `GlassPhotosPicker`, SwiftUI's `PhotosPicker`: a glass trigger that
  opens the system photo picker (`PHPickerViewController` on iOS, the
  Android Photo Picker or document picker on Android) with
  `maxSelection` and a `GlassPhotosPickerFilter` (images, videos, any).
  `pickGlassPhotos()` opens it from any trigger. Picks arrive as
  `GlassPickedPhoto` local copies (path, video flag, MIME type, image
  size). No new dependencies and no permissions.
- Android: the package now ships a small Kotlin plugin
  (`AdaptiveLiquidGlassPlugin`) that only hosts the photo picker; the
  Material 3 path stays pure Dart.
- Motion measured against SwiftUI on iOS 26.4: `GlassDisclosureGroup`
  springs with response 0.29 (was 0.35, damping 1.0); `GlassRefresh`
  snaps back with 0.47 / 0.77 (was 0.35 / 0.8); `GlassColorPicker`'s grid
  ring swaps at once (was a 150 ms fade). New
  `tool/fidelity/record_component_motion.sh` and `component_motion.py`.
- Measured against SwiftUI (iOS 26.4) and pinned in the reference tests:
  `GlassLabel` gap 6 -> 12; `GlassWheelPicker` rows 21 -> 22 pt (band,
  width and row height confirmed); date wheel band 32 -> 30.67;
  `GlassSearchable` active field 12 pt from the sides and 12 above the
  keyboard (was 16/8), idle 28 from the sides and bottom, and Cancel is now
  iOS 26's 48-pt glass xmark circle 12 pt from the field; the full-screen
  cover's close button is a 44-pt circle flush with the safe area (was the
  30-pt regular icon button); the colour row swatch has iOS's hue ring
  (3.33 pt) and 1.67-pt gap. Links and the time capsule already matched.
- `GlassTabBar`, native mode, dark: a quick tap's travelling lens no
  longer shows a grey veil. UIKit's clear glass lifted black to about 40
  grey levels under the lens; it is now shaded as the bar's light fades,
  as iOS's lens lets the bar show through (tap frames 0-10 mean |diff|
  against SwiftUI's `TabView` 4.9 -> 4.0; held and dragged lenses keep
  their look).
- Accessibility: high contrast (`MediaQuery.highContrastOf`) now draws
  the shader and degraded glass as a solid surface, as Reduce
  Transparency does, so text over glass keeps its contrast. Native iOS 26
  glass follows Increase Contrast itself; Material is unchanged.
- Accessibility: `GlassToggle` draws iOS's "I" and "O" marks on its track
  when On/Off Labels is on (`MediaQuery.onOffSwitchLabelsOf`).
- Shader glass: the touch glow is about 6× fainter, matching SwiftUI's
  (measured luma lift 0.027 light / 0.041 dark, SwiftUI 0.012–0.019 /
  0.041–0.066; it was 0.175 / 0.238).
- `GlassRefresh` / `SliverGlassRefresh`: pulling reveals the spinner's
  spokes one by one, as `UIRefreshControl` does, instead of filling a
  ring that then jumps to the spinner. `color` now tints the spinner.
- `GlassRefresh`: no tiny disk is left over the content after a refresh
  (the snap-back now ends at exactly 0).
- Accessibility: large text (Dynamic Type / `MediaQuery.textScaler`) no
  longer overflows or cuts text off. Buttons, chips, links, pickers, the
  compact date picker, text and search fields, menus, alerts, action
  sheets and toasts grow and wrap (alerts stack their buttons at the
  accessibility sizes and scroll); fixed-height chrome (the floating tab
  bar, the inline navigation title, segmented controls, wheels, badges and
  accessory gauges) keeps its default text size, as iOS's. Nothing changes
  at the default text size.

## 0.1.9 (2026-10-11)

- Tab bar: `GlassTabBarItem.spacer()`, an empty slot (e.g. under a
  floating action centred over the bar) with no tap target and no
  accessibility node, on both paths. A press released over it leaves the
  lens on the selected tab.
- Fix: `GlassBackButton`'s chevron now mirrors in right-to-left layouts.
- Fix: Material `GlassMenuButton` draws destructive items in the theme's
  error colour.
- Fix: `GlassMenuAnchor` no longer creates its animation controller in
  `dispose()` when the menu was never opened (threw "Looking up a
  deactivated widget's ancestor is unsafe" in debug before Flutter 3.47).
- Depends on `cupertino_icons`, so the icons the package draws render
  without the app adding it.

## 0.1.8 (2026-10-10)

- Sheets: `showGlassSheet` and `GlassSheet` take an optional `cornerRadius`
  and `grabberSize` (defaults stay iOS 26's 38 and 34.67 x 5). On the
  Material path `cornerRadius` rounds the bottom sheet's top corners.
- Tab bar: `GlassTabBarItem.custom(iconWidget:, activeIconWidget:)` for
  SVG or image icons, drawn in the bar's icon size and colour. Breaking:
  `GlassTabBarItem.icon` is now nullable (null for custom items).
- `AdaptiveLiquidGlass.reduceTransparency`: overrides the system's Reduce
  Transparency (null follows it). `true` draws every glass widget as its
  opaque fallback, native glass included, on any platform, to test those
  fallbacks or back an in-app setting.
- `GlassFloatingActionButton` and `.extended(label:)`: a real Material 3
  `FloatingActionButton` on the Material path, a large prominent glass
  button (circle, or capsule with the label) elsewhere.
- `GlassScaffold.floatingActionButton`: floats at the end, 16 above the
  bottom bars (or the safe area); the body keeps its padding.
- `GlassAdaptive(glass:, material: (context) => ...)`: your own widget on
  the Material path, the glass one elsewhere; follows the render mode, so
  app code never checks the platform.
- Material `GlassSearchable`: scopes show only while search is active, as
  on iOS (in the open search view, then under the bar while a query
  remains); they were always visible.
- `GlassScaffold.hideBottomBarsWithKeyboard` (default true): the tab bar,
  toolbar, accessory and floating action button step aside while the
  keyboard is open, instead of riding up onto it; they stay while focus
  is inside them. `GlassScaffold` is now a `StatefulWidget`.
- Tab bar: `materialStyle: GlassMaterialTabBarStyle.edgeToEdge` draws
  Material 3's full-width `NavigationBar` on the Material path, safe area
  inside; `GlassScaffold` drops its gap and pads the body to match.
  `onSearch` becomes a last destination there.
- `GlassLargeTitleScrollView`: a `SliverGlassNavigationBar` over a body
  that scrolls itself (a `ListView`, a paged list). A list in
  `SliverFillRemaining` took every drag, so the large title never
  collapsed.
- Fix: the Material tab bar's floating capsule no longer grows by the
  status bar's height (NavigationBar padded itself by the top inset).

## 0.1.7 (2026-10-09)

- pub.dev metadata: a searchable description, topics `glassmorphism`,
  `ios` and `widget`, and a `repository` link.
- README: links the Medium write-up on how the glass was measured.

## 0.1.6 (2026-10-09)

- pub.dev's Example tab shows the quick start (`example/example.md`);
  0.1.5 still showed the test harness's `example/lib/main.dart`.

## 0.1.5 (2026-10-09)

- Example: `example/lib/quick_start.dart`, a small app with the main
  widgets, replaces the Flutter template on pub.dev's Example tab
  (`example/README.md`); the README's quick start links to it.
- README: Known limitations list the tab bar gaps, the components with
  unmeasured geometry and the picker menu's first-tap issue.

## 0.1.4 (2026-10-09)

- `GlassTabBar` motion, measured frame by frame against SwiftUI's
  `TabView` (iOS 26.4):
  - The lens is the same size as iOS's on press, tap and drag (within
    ~1 pt), and the idle pill matches.
  - A tapped lens travels at iOS's speed (a selection change no longer
    restarts it as a faster slide), lifts 7.0 pt as iOS's does, and the
    new pill fades in late, as on iOS.
  - The bar's light and glow on press and drag, and the first frames'
    brightness, follow iOS's.
  - The lens no longer bends page text or the bottom accessory.
  - Labels beside the search tab sit where iOS sets them.
- `GlassSearchable` in the navigation bar clears the status bar.
- A centred `GlassMenuAnchor` menu (picker) stays on screen near the edges.
- README: a tab bar demo GIF.

## 0.1.3 (2026-10-08)

- README: fidelity numbers from the latest device run (59/75 strict
  passes, median ΔE 1.19) and the install snippet points at the current
  version.

## 0.1.2 (2026-10-08)

- Internal: nine `lib/src` files renamed to match the class they hold;
  the shader test seam moved onto `GlassProgram`. No public API change
  (code importing `src/` paths directly must update them).

## 0.1.1 (2026-10-08)

- README: demo GIF and dark-mode component screenshots, served from GitHub
  so they render on pub.dev.

## 0.1.0 (2026-10-08)

First stable release. The 0.1.0-dev.x series is folded in below.

- `GlassEmptyState` sits where SwiftUI's `ContentUnavailableView` does
  (measured; it was 2.5-10 pt low): a fitted bottom inset, and a taller
  icon gap for `.search`.
- `GlassButton`'s glass label is opaque black over light content, as
  SwiftUI's `.glass` button draws it (measured; it read 38,38,38).
- `showGlassFullScreenCover`:
  - The slide's timing and curves are fitted from a screen recording of
    SwiftUI's `.fullScreenCover` (440 ms in, 406 ms out, within 0.6% of
    the screen's height RMS; were estimated).
  - `dragToDismiss`: drag the cover down to close it, like a sheet (a
    quarter of its height or a 700 pt/s fling; springs back otherwise;
    a semantics dismiss action; `PopScope` respected). Off by default,
    as SwiftUI's cover has none.
  - `showsCloseButton` (+ `closeButtonSemanticLabel`): a glass xmark
    circle top-trailing; a Material close icon on Android.
* `GlassPicker.style` (`GlassPickerStyle`): `inline` rows with a checkmark
  for a `GlassListSection`, and `navigationLink`, a row with the current
  choice and a chevron that pushes a page of the choices (like SwiftUI's
  `.pickerStyle(.inline)` / `.navigationLink`). Material 3 counterparts.
* `GlassLabel`: SwiftUI's `Label(_:systemImage:)`, an icon and title
  with vibrant label colours on glass (`GlassLabelLayout` picks the parts
  shown; geometry estimated). `GlassLabelStyle` is now public.
* `GlassLink` and `GlassShareLink`: glass triggers for SwiftUI's `Link` and
  `ShareLink`. Callbacks only (`onOpen(Uri)`, `onShare`); the app wires its
  URL launcher or share plugin.
* `GlassColorPicker`: iOS 26's `ColorPicker` row (label and swatch) opening
  a glass sheet with a preset grid, a spectrum square and hue bar, an
  opacity slider and a hex field; a Material 3 list tile and bottom sheet
  on Android. Geometry estimated, not yet measured.
* `GlassSearchable`: iOS 26's `.searchable` presentation around
  `GlassSearchField` — Cancel button with a spring, suggestion rows on a
  glass platter, scopes as a `GlassSegmentedControl`, `navigationBar` or
  `bottom` placement, driven by `GlassSearchController`. Material:
  `SearchAnchor`. Geometry estimated, not measured.
* `GlassRefresh` and `SliverGlassRefresh`: iOS 26's pull to refresh
  (SwiftUI `.refreshable`) with a glass spinner, haptic on trigger and a
  spring snap-back; `RefreshIndicator` on Android. Geometry estimated, not
  yet measured.
* `GlassDatePicker.style` (`GlassDatePickerStyle`): `graphical` renders the
  calendar inline (`GlassCalendar` is now public, with `showWeekNumbers`),
  `wheel` renders day/month/year columns on one glass surface
  (`GlassDateWheel`). `GlassDatePicker.pickerMode` (`GlassDatePickerMode`):
  `time` is an hour:minute capsule opening a wheel time picker (12/24-hour
  per `MediaQuery.alwaysUse24HourFormat` or `use24HourFormat`,
  `minuteInterval` respected); `dateAndTime` shows both capsules.
  Material: `CalendarDatePicker`, `showTimePicker`. Wheel geometry
  estimated, not yet measured.

## 0.1.0-dev.10

* `Glass` presets: `Glass.frosted`, `Glass.crystal`, `Glass.smoke`,
  `Glass.accent` and `Glass.tinted(color)`, all composed from the existing
  material API.
* `GlassActivityIndicator`: iOS's spinner as a standalone widget
  (`CircularProgressIndicator` on the Material path).
* `GlassWheelPicker`: SwiftUI's `.pickerStyle(.wheel)` in a glass surface
  with a clear-glass selection band and haptics (`ListWheelScrollView` on
  the Material path).

## 0.1.0-dev.9

- Add light and dark screenshots with plain backgrounds to the pub.dev gallery.
- Keep photo-background screenshots as additional glass-effect examples.

## 0.1.0-dev.8

- Add light and dark iOS example screenshots to the pub.dev package gallery.
- Remove the private repository link from package metadata.

## 0.1.0-dev.7

* New components (Material 3 counterparts on Android):
  - `GlassTextField`, with `GlassTextField.password`.
  - `showGlassToast`, with `GlassToastAction` and `GlassToastHandle`.
  - `GlassListSection` and `GlassListTile`: iOS 26's inset-grouped list,
    measured against SwiftUI on iOS 26.4.
  - `showGlassActionSheet`: iOS 26's confirmation dialog, measured.
  - `GlassChip`, `GlassBadge`, `GlassPageControl` and
    `GlassProgressIndicator` (geometry estimated, not yet measured).
* `AdaptiveLiquidGlass.initialize()` preloads the shaders before the first
  frame.
* `GlassMenuController` drives slide-to-select from an outer gesture
  (`glideTo`, `endGlide`, `cancelGlide`).
* `GlassScrollEdgeStyle.progressive` on the navigation bars: an opt-in
  graduated blur under the bar. The default is unchanged.
* Rounded rectangles use a continuous (iOS-style) corner
  (`GlassConstants.cornerZone`).
* Interactive glass stretches toward a finger dragged past its edge, and
  shows a focus ring under keyboard focus.
* `GlassTabBar` re-measured against SwiftUI's `TabView`: selected and
  unselected colours, pill, icon and label sizes, and the bar's glass.
* Accessibility: one screen-reader node per control; explicit labels
  replace the visible text; `semanticLabel` on `GlassPicker`,
  `GlassMenuItem`, `showGlassPopover` and `GlassSearchField`; tapping
  outside a menu or picker is announced as "Dismiss".
* Fixes:
  - Glass and the text on it now follow one brightness (the theme's),
    including inside dialogs, sheets, popovers, menus and toasts. Behaviour
    change: a `MaterialApp` with no dark theme now gets light glass on a
    dark system.
  - `GlassTabBar`: the pill no longer stops on a different tab from the
    selected tint when `selectedIndex` does not change, and the held lens
    no longer draws black on the native path.
  - `GlassToggle` returns to `value` when the parent rejects a change.
  - The tab bar's search button had no screen-reader tap action; disabled
    stepper halves still offered one.
* Includes code adapted from liquid_glass_widgets (MIT); see
  `THIRD_PARTY_NOTICES`.

## 0.1.0-dev.6

* Fix: on iOS 26 (native glass), content no longer flickers as it scrolls
  under the navigation bar. The scroll edge keeps its fade but drops its
  blur there, since Flutter cannot blur UIKit views in place.
* Fix: labels on glass no longer flip between light and dark while content
  scrolls past. A flip now needs the backdrop to move clearly past middle
  grey, on two samples in a row.

## 0.1.0-dev.5

* New components, each measured against SwiftUI on iOS 26.4:
  - `showGlassAlert` and `showGlassConfirmationDialog`, with
    `GlassDialogAction`.
  - `showGlassPopover` and `GlassPopoverAnchor`.
  - `GlassPicker` (menu style).
  - `GlassStepper`.
  - `GlassDatePicker`, the compact style with a glass calendar.
  - `GlassContextMenu`.
  - `GlassTabBar.onSearch`, iOS 26's search tab.
* `showGlassSheet` takes `detents` (`GlassSheetDetent.medium`, `.large`,
  `.fraction`, `.height`):
  - It drags between detents and dismisses on a drag or fling down.
  - At `large` it is edge to edge and opaque, with the screen's corners.
  - It is its own route now, so it needs no Material ancestor.
  - Breaking: `isScrollControlled` is removed; use `detents`.
* The earlier components were re-measured against SwiftUI:
  - The segmented control is 32 pt and the slider thumb 37 pt.
  - The toolbar is 48 pt, 28 pt from the screen's edges.
  - The menu opens over its button, with icons at the start.
  - Swipe actions use SwiftUI's compact and stacked layouts.
  - Toggle, slider, segmented control and stepper colours are measured, in
    light and dark.
* `GlassSystemColors`: iOS 26's red, blue, orange and green.
* Fixes:
  - Glass labels on a light page inside `GlassScaffold` were white.
  - A grey band appeared on the tab bar next to an accessory.
  - The menu button's glass drew over its open menu.
  - Material's letter spacing leaked into glass text; iOS tracking is now
    applied.
  - Text in glass routes fell back to Flutter's debug style (underlines).
  - Components threw without Cupertino localizations.
  - With an accessory, the tab bar widens to the accessory's width, as on
    iOS.
* Tooling: `tool/reference/capture_components.sh`,
  `measure_components.py` and `compare_components.py` score every
  component against SwiftUI per path.

* `GlassScaffold`: an iOS 26 screen in one widget. The navigation bar sits
  on top, the tab bar or toolbar floats at the bottom with an optional
  `GlassBottomAccessory`, and the body runs under the bars, padded clear
  of them.
* `GlassToolbar` and `GlassToolbarSpacer`: the floating bottom toolbar.
* `GlassToggle`, `GlassSlider` and `GlassSegmentedControl`: their thumbs
  turn into clear glass lenses while pressed.
* `showGlassSheet` and `GlassSheet`: a floating glass sheet.
* `GlassMenuButton` and `GlassMenuItem`: a glass pull-down menu.
* `GlassSearchField`: a glass search capsule.
* `GlassSwipeActions` and `GlassSwipeAction`: list swipe actions with
  tinted glass capsules, a full swipe and a haptic.
* `GlassTabBar`: a selection haptic as the dragged lens reaches each tab
  (`enableFeedback`).
* Internal: one class per file, and fixed colours moved to `GlassColors`.
  The public API is unchanged.

## 0.1.0-dev.4

* `GlassTabBar`, matched frame by frame to iOS 26.4's tab bar (Kept):
  - The lens is shader glass. It bends the page and bar behind it outward
    into its rim (a dark, colour-split band along its long sides), and
    draws the tinted tabs over that in their own pass
    (`tab_lens_content.frag`): pulled inward towards the lens's round
    ends, softly blurred, keeping their colour. Teal-cyan rim, no white
    wash; tabs under it are magnified about their own centres.
  - The bar is shader glass fitted to UIKit's bar (flat fill, even 1 pt
    rim, lighter frost). It lights up around a held lens and evenly while
    the lens is dragged, fading after release.
  - The lens follows the finger with a continuous spring (no stutter) and
    trails it as iOS's does; tapping a far tab sends it across and
    settles it on arrival. The selected tint no longer flickers.
  - An explicit `mode:` still wins.
* `GlassVariantConstants`: `lensVertical` (bend mostly where the outline
  faces up or down), `rimTint` and `rimHue` (a tinted rim). All default to
  off.
* `GlassButton` / `GlassButton.icon`: SwiftUI's glass and prominent button
  styles, destructive and cancel roles, control sizes, border shapes,
  disabled and loading states; Material 3 buttons on Android. Sizes
  measured from SwiftUI (`tool/reference/controls.json`).
* `GlassBackButton`, `GlassNavigationBar` (inline title) and
  `SliverGlassNavigationBar` (collapsing large title): iOS 26's navigation
  bar, measured from SwiftUI; `AppBar` / `SliverAppBar.large` on Android.

## 0.1.0-dev.3

* `glassEffect(onPressed: ...)`: a glass button in one line, same as
  `LiquidGlass.onPressed`.
* `GlassTabBar` and `GlassTabBarItem`: iOS 26's floating tab bar. The
  selected tab sits on a pill; pressing turns it into a clear glass lens
  that overhangs the bar and magnifies the tabs under it, dragging slides
  it between tabs, and letting go springs it to the nearest tab (sizes and
  timing measured from iOS 26.4). Works in every render mode, follows the
  reading direction and Reduce Motion, and exposes each tab as a selectable
  button to assistive tech.
* Tabs shrink evenly to fit the width the bar is given (`itemWidth` is
  now the maximum), so five tabs fit a phone.
* Tab bar motion measured frame by frame against iOS 26.4's own tab bar:
  pill 7.55 wider than the 86.15 tab spacing; the lens (114 × 74) grows on
  a 0.38 s spring, trails the finger on a 0.3 s spring at 1.06× its offset
  from the bar's centre, wobbles in height with its acceleration, and
  settles back with a squash on a 0.36 s spring; the bar grows towards the
  lens; tabs under it magnify 1.21 × 1.10. The tabs now lie beneath the
  lens glass, so it refracts them at its rim.
* `GlassTabBarItem.activeIcon` (the selected tab's icon) and `.badge` (a
  count or short text in a red capsule, a dot when empty; read with the
  tab by assistive tech).
* On the Material path (Android by default) the bar is a Material 3
  `NavigationBar` in the same floating capsule, with ripple and badges.

## 0.1.0-dev.2


### Task 17d — noise floor, tone LUT, hard target met

- Certified fidelity: 46/75 scenes pass (SSIM ≥ 0.97, ΔE ≤ 2.0), median
  SSIM 0.9828 / ΔE 1.09, min SSIM 0.9532, 0 scenes below 0.95 (75 in-set;
  held-out 48-scene set 18/48, min 0.9470).
- Tone LUT: piecewise-linear 9-knot input→output curve per variant set,
  measured from grey flats (covers below the 0.15 code floor); small dark
  shapes gain a `toneLift`.
- Clear glass: lens max-min grid (`lensSizeRef`/`lensStrength`), rim mix,
  post-blur share; regular dark: anisotropic frost (`blurAspectPower`).
- Noise floors: SwiftUI-vs-SwiftUI repeat floor is exactly zero
  (bit-deterministic simulator); SwiftUI-vs-UIKit cross-API floor
  committed; `compare.py --floor` adds report-only within-noise verdicts.


* Native glass is SwiftUI's own: native mode hosts a `GlassEffectContainer`
  with a `.glassEffect` view per member (was UIKit `UIGlassEffect`), so it
  matches SwiftUI pixel for pixel, follows `MediaQuery.platformBrightness`
  like the shader path (and re-themes when it changes at runtime), draws
  circles as circles and supports `unionId`.
* **Breaking:** native glass is the default on iOS 26+; `auto` picks it from
  the first frame (the iOS version is read synchronously at startup).
  `LiquidGlassThemeData.nativeEnabled` is removed; use `mode:` or
  `defaultMode: GlassRenderMode.shader` to opt out.

* `Widget.glassEffect(glass:, shape:, glassId:, unionId:, padding:)`: one-line
  glass, mirroring SwiftUI's `.glassEffect(_:in:)`.
* `LiquidGlass.padding`: insets the child inside the glass (directional).
* `LiquidGlass.adaptiveForeground` (default `true`): text and icons on glass
  take a readable label colour (the Material on-colour on Android); explicit
  colours still win.
* `LiquidGlass.onPressed`: glass as a button, with button semantics, focus,
  Enter/Space activation and interactive glass unless the glass opts out
  with `interactive(false)`.
* `Glass` remembers an explicit `interactive(false)`, so it no longer equals
  the plain preset.
* `LiquidGlass.precache()` is optional: shader glass draws as a blur until
  the shader loads, then switches in place.
* Android and the other non-shader paths no longer load the shader.
* `concentricRadius` is no longer exported.
* Android is declared as a supported platform (a Dart-only plugin entry).

* **Breaking:** `GlassMotionConstants.pressScale` is replaced by
  `pressGrowthArea` and `pressScaleMax`: a pressed shape grows by about the
  same area whatever its size (`sqrt(1 + pressGrowthArea / (w·h))`, capped),
  as SwiftUI does, so small shapes grow more than large ones.
* Press-in and release use separate springs (`releaseResponse`,
  `releaseDamping`); press, release and morph springs, press stretch and
  glow radius are refitted to lossless SwiftUI recordings.
* Shader fidelity: every reference scene is at SSIM ≥ 0.95 against SwiftUI
  (minimum 0.9532, median 0.983, median ΔE 1.09), with a per-variant tone
  curve, anisotropic frost, a wide frost tail and a refitted clear lens.
* Example: an Android host, a dark theme for the gallery, and motion-scene
  harness entries (`-motion`, `-dump`); harness entries default to the
  shader unless `-mode native` is passed.

## 0.1.0-dev.1

* First development release: `LiquidGlass`, `GlassGroup`, `Glass`,
  `GlassShape`, `LiquidGlassTheme`, `GlassBackdropSource` and
  `GlassForeground`; shader glass fitted to SwiftUI on iOS, Apple's native
  glass on iOS 26+ (opt-in), Material 3 on Android.
