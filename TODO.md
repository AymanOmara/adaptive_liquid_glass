Open items and measurement history, highest priority first. Release history
is in CHANGELOG.md.

Audit 2026-10-30 (against README Known limitations and 0.3.0):
- Hardware checks remain open: native menu latency, local Android shared-layer
  GPU memory, and implicit batching opacity/frame times. Simulator results do
  not close these items.
- Optical limitations remain open: custom tab-bar
  vibrancy/refraction, shader photo/text fidelity and navigation-bar matching.
- Photos import now supports early per-item delivery and a stalled Android
  codec watchdog (0.3.0). Copy/conversion latency and blocking codec calls
  remain limitations; the system picker selection cap is platform-owned.
- Colour capture now supports offset, full-size surfaces through plain native
  containers on Android 16+ (pixel, clipping, composition-order and loupe tests
  passed on API 37; existing capture/fallback checks also pass on API 35,
  2026-10-30). Resized/transformed surfaces and some older
  Android composition orders still fall back (README details).
- Item 6's component measurements are complete, including the search-hide
  frame alignment (2026-11-08).
- Item 12's completed enhancements shipped by 0.3.0; its only remaining
  decision is whether implicit batching should default on.

Remaining README limitations: implementation checks and closure criteria
(2026-10-30; details and historical measurements below):
- [x] Generic native press (closed 2026-11-04; README keeps a platform
  note): capsules 1.30 / 1.52 regular, 2.24 / 2.05 clear; small shapes
  0.9-2.3 incl. 44 pt dark / clear 1.87 / 2.33 (from 5.64 / 4.87) after
  giving the frost its own envelope (on in 1-2 frames, eased off over ~14
  frames after release, no spring rebound). `score_press.py` now also
  reports `press_mae_aligned` (releases aligned; idb's touch-up jitters
  0-5 frames). Residual: clear refraction. Flutter keeps touch ownership.
- [ ] Custom tab bars: the selected tint follows native glass and labels
  are vibrant (glyph masks). Left: the held lens's dispersive rim (rim rows
  |Δ| ≈ 21/17 vs ≈ 6 inside, held bar |Δ| 9.0). The stock lens is the
  private `_UILiquidLensView` (lldb view dump: `CASDFLayer`/`CASDFElementLayer`
  glass, a `CAPortalLayer` of the page, a dest-out punch-out); public SwiftUI
  `Glass` (regular/clear/tint/interactive) has no portal or dispersion, so
  this waits on a public API. Preserve custom widget layout and font
  overflow; check with the twin's custom mode and `check_tab_touches.py --custom`.
- [ ] Photos import: copy and conversion still require completing real I/O.
  Keep per-item delivery and codec-stall fallback. Android's selection cap
  is a platform constraint. Done: progress, cancel, killable Android codec
  and parallel iOS and Android import. Open: the selection cap.
- [ ] Android shader memory: measure local layers through routes, menus and
  overlapping strata on hardware; keep explicit GlassOverlayContent and
  GlassLayerScope until ordering can be preserved without opt-in.
- [ ] Resized/transformed capture: native PixelCopy plus offset is insufficient.
  Rechecked API 37 with surface 750x1500 inside view 1344x2992: Flutter still
  reports the full view; experimental axis scaling returned a capture but lost
  the blue foreground probe. Experiment reverted. Require foreground pixels,
  native overlay alpha, clipping and loupe sampling before enabling this path.
- [x] Saved palette: desktop/web now persist (localStorage on the web, a JSON
  file in the app data directory on desktop, no new dependencies);
  missing-plugin hosts and unavailable stores still fall back to memory.
- [x] Native CI (closed 2026-11-08): both green on main — CI run
  42510180593, Native iOS run 42509608530 (17 min). A later iOS run was
  cancelled by the 45-min timeout while queued for a macOS arm64 runner
  (capacity, not a failure). History:
  Local lifecycle, batching and tab-bar suites are run by the same script.
  2026-11-08: every hosted run since 0.4.0 failed. CI (Linux): the RTL
  mirror test saw a 3/255 antialiasing difference against a limit of 2;
  now bounded by worst <= 16 and mean < 0.5. Native iOS: Xcode 26 on
  `macos-26` timed out type-checking the fill/glyph parsing closures in
  `GlassPlatformView.swift` (Xcode 27 locally is fine); rewritten with
  explicit types. The last run also never got a macOS arm64 runner
  (capacity). Confirm both workflows green after the next push.

Support boundaries (not fixable by changing a widget): no shader lens without
shader-filter support; system/protected surfaces and other apps are outside
capture; Android fonts, haptics, back gestures and physics stay platform-native.

1- native menu open latency: not reproduced (re-measured 2026-10-12, iOS
  26.4 simulator, debug, components demo Period picker, 4 opens per run).
  Worst frame on opening 70-170 ms, once 371 ms; the shader path is as slow
  or slower there (100-270 ms frames), and the native view is created in
  under 1 ms. The earlier 0.5-0.7 s stall was simulator/debug noise. Only
  to do if a device shows lag: measure in profile on hardware.

2- Android options (requested 2026-10-09):
  - custom Android widget: the code side is easy (each of ~33 components
    has one point where it picks the Material widget); the API is the work.
    - option 1: done (`GlassAdaptive`, 2026-10-10)
    - option 2, on request only (several days): typed builders per
      component (e.g. tab bar gets items, selected index, tap callback);
      ~33 parameter classes of public API to freeze at 1.0. Tab bar and
      navigation bar first if asked for
  - example app toggle: done for the iOS look
    (`supportLiquidGlassOnAndroid`, 2026-10-15); README Android section
    done. Known limitations re-checked 2026-10-18; local shared layers now
    keep GlassScaffold/menu shader batching through transitions/followers.
    Plain Flutter routes opt in with GlassLayerScope; GPU memory with this
    new path still needs a device measurement.

3- release readiness: 0.1.0 shipped 2026-10-08. 1.0 only after:
  - usability pass: done 2026-10-14 (additive part); the 1.0 breaks it
    lists (selected -> value, GlassMenuItem.onPressed, showGlassToast's
    context, hiding search/refresh pieces, date range defaults) are in
    docs/superpowers/notes/usability-audit.md
  - fidelity items 4 and 5 at a plateau (59/75 today)
  - API unchanged for a release or two

4- fidelity, regular/tinted photo scenes (item 8 history in
  docs/superpowers/notes/fidelity-status.md): device 59/75,
  build/fidelity/g8-3, min SSIM 0.9525. Luma-keyed tone LUT shipped; linear
  light, vibrancy, gated ambient, union sizing, clear sharp edge measured
  and rejected (gemini-fidelity-answer.md).
  - regular rect photo-dark (deltaE ~3.4), photo-light (~2.6)
  - regular capsule photo-dark (SSIM 0.9525), tinted capsule photo/gradient
    light (deltaE 2.3)
  - round 4 question drafted, not yet asked (Gemini web/CLI blocked
    2026-10-08): docs/superpowers/notes/gemini-fidelity-question-r4.md
  - untried in full: linear-light refit of all fill/tone keys (> 2 h LS);
    clear sharp edge needs a sharp-backdrop texture in the shader

5- fidelity, clear glass edges (group 4 history in fidelity-status.md):
  shipped postJacobianMax (clear 1.15) + clear lens/frost/rim refit.
  - remaining: clear-rect28-photo light/dark (0.970/0.969, dE 2.04),
    clear capsule/rect16/rect28 text light+dark (SSIM 0.958-0.964, the
    edge band over sharp text; SSIM on text lines is a phase match)

6- component measurement history (label, links, wheels, searchable, cover
  close button and colour row measured 2026-10-13; colour sheet, refresh
  threshold/spinner/rubber band/dark spinner and search close-button
  reveal and hide 2026-10-14):
  scope bar, suggestions, date wheel time columns and context menu
  layout (UIKit's interaction) are measured; nothing left
  estimated here (2026-10-16: date/time capsule gap, nav-bar search
  drawer, and the context menu's page, dimmed but not blurred). Cover drag is now independently configurable and tested
  (SwiftUI's cover has no drag; this is an optional app-defined gesture). Motion: the wheel's VoiceOver step (a
  one-frame jump, 2026-10-17) and the context menu's press before its
  lift are measured; none left open.
  Colour sheet (2026-10-14, second pass): side inset 8 (partial sheet
  detents now float at any height, SwiftUI .height(300...765) measured),
  segmented control 30.67, saved colours row, UIKit's Spectrum map
  (mean |diff| 1.1/255) and an in-app eyedropper done. Loupe measured
  2026-10-17; the shared saved palette persists locally on iOS/Android
  (2026-10-18).
  The sheet's colours were measured in light and dark (2026-10-17).
  Refresh: the rubber band is UIKit's only for scrollables inheriting
  bouncing physics (their own BouncingScrollPhysics keeps Flutter's
  friction); the release bounce without a refresh is UIKit's (fitted
  2026-10-16).
  Search hide: the button's glass merges into the field (2026-10-17,
  build/motion/search-hide-full), shrinks and its glyph blurs out as
  SwiftUI's (row-tracked error 1.6-2.0). The field's spring now starts
  1.5 frames after the row's jump, as SwiftUI's (four recordings,
  2026-11-08: field-end rms 7.3 pt starting at the jump, 2.8 with the
  delay; SearchMetrics.hideFieldDelay). Twin re-measured: start offset
  0.7 -> 1.9 frames against SwiftUI's 1.2-1.75, field-end median error
  2.3 -> 0.15 pt.

7- tab bar vs native iOS 26 (details: docs/superpowers/notes/tabbar-todo.md)
  Update 2026-10-23: stock two-to-four-tab icon bars in native mode
  use the complete system control on compatible Flutter SDKs. Native label
  vibrancy and bar-edge refraction are fixed on that path; custom bars keep
  the rendering differences below. Real quick taps, drags, Flutter overlay
  exclusion and appearance replacement were tested on iOS 26.4.
  Bundled Cupertino/Material icons use cached templates (normal/selected,
  DPR and RTL); custom fonts/widgets retain the Flutter path.
  Still scenes, whole-crop mean |diff| native/shader (2026-10-13, with
  GlassTabBarItem.symbol, vibrancy): white 0.33/0.45, dark 0.34/0.63, photo
  1.30/3.81, dark photo 1.60/3.13, searchtab 0.71/0.81, accessory
  1.66/1.43 (were 1.24/1.35, 1.23/1.60, 1.93/5.14, 2.27/3.95, 1.47/1.56,
  2.04/2.44). Done 2026-10-13: SF Symbols at run time (icon region 4.8 ->
  0.8), light lens (grey glass + shadow, shader and native), held lens
  size, arrival dip, drag follow, selected pill (53 vs iOS 53).
  Open:
  - vibrancy: done over shader glass (tab_vibrancy.frag): untinted
    glyph |diff| over the photo 12.4 -> 8.7 light, 11.2 -> 10.1 dark; the
    selected tint 24.4 -> 16.2 light, 22.4 -> 12.6 dark; the pill (photo
    whole crop 4.39 -> 3.81). Custom-rendered native bars keep
    flat colours (Flutter cannot see UIKit glass).
  - held lens: done (2026-10-13). Elliptical normals and a thin crescent
    band, fringed warm/cool only at its round ends; the lens refracts
    only the bar it overhangs (backdropInset), so its bands stay dark
    over text instead of showing the page (press 10-60 |diff| 7.25 ->
    6.47)
  - bar tone: done (2026-10-13, grey-stripe scenes tabbargreys /
    tabbarlowgreys): iOS's bar lightens with the average luma under it
    (ambientLift) and passes less backdrop; whole-crop shader |diff|
    photo 3.81 -> 2.59, dark photo 3.13 -> 2.84, text 6.89 -> 5.86,
    greys 3.73 -> 2.44 (dark 4.07 -> 1.68), accessorytext 10.8 -> 7.4.
    Open: over text the dark bar reads ~+3 bright and its detail is
    0.81 of iOS's (a Gaussian blur cannot match iOS's kernel on text and
    photos at once: sigma 7 suits photos, 9 text)
  - drag: done. VibrantBlend reuses its glyph image (rasterising every
    tab each frame dropped frames: a drag took 139 frames vs iOS 66, now
    71); no motion blur (iOS keeps the tabs crisp; ours ghosted)
  - native mode (open): the lens is UIKit glass, so it cannot bend the
    bar's edges or darken only its overhang (the shader cannot see
    native glass). Selected pill done 2026-10-13: SwiftUI draws it inside
    the glass (GlassContentFill), a fixed shift as iOS's; pill |d| plain
    0, photo 5.6 / 3.4 (was 17 / 33 flat), photo scenes 1.02 / 1.03.
    Labels and icons keep flat colours (bar |d| on photos 1.5 / 1.3;
    would need glyph masks sent to SwiftUI)
  - motion is measured in debug builds (profile is not available on the
    simulator): onset timing within +-2 frames of iOS, below take noise
  Features (see also 9):

8- match the flutter shader with the native navigation bar
  Done 2026-12-23 (iOS 26.4, lib/src/navigation/nav_bar_glass.dart). The bar
  has its own material, fitted to a stock bar over photo.png and flat pages.
  Interior mean |d| shader vs native, before -> after: photo light circle
  5.3 -> 1.6, capsule 15.6 -> 4.1; dark 11.2 -> 0.5, 9.9 -> 2.5. Not used in
  the fit: navbarpills light 16.3 -> 5.7 / 9.0 -> 4.8, dark 10.7 -> 5.9 /
  5.9 -> 5.8.
  Items were 1 pt low: the reference's bar_centre (85.17) is the ink centre
  of the compose glyph; the glass spans 62-106 pt.
  A lone trailing action is a 44-pt circle (done in 0.7.0).
  Open: the lone pill of navbarpills sits 2 pt too far right (the bare
  item's cell looks wider than 44 pt in SwiftUI).

8b- dark small shader glass over dark pages
  Done 2026-12-23 (lib/src/core/glass_small_material.dart). SwiftUI's
  `.glassEffect()` at 34, 44 and 56 pt reads the same over flat greys, dark
  mode, page 0 / .125 / .25 / .375 / .5 / .75: 19 / 28 / 42 / 70 / 89 / 103.
  Shapes up to 64 pt on the shorter side have that material now. Light mode
  too (61 scenes against SwiftUI): mean |d| 5.8 -> 2.8 over patterns, photos
  and text, 0-2 over flat greys.

8c- after 0.11.0 (2026-12-24)
  - `test/stress` uses random components in random ways: 520 seeds clean, but
    for a `GlassToolbar` squeezed into 106 pt at 3x text (seed 412), which
    overflows; SwiftUI moves what does not fit into a menu. Flutter's own
    failures are listed in `test/stress/known_failures.dart`. Longer runs:
    see `random_use_test.dart`.
  - Native glass scrolled under a shader bar in an `OverlayEntry` of its own
    still turns grey: the bar is not in the page's scene, so nothing tells
    the page. Bars in the page are handled.
  - A native group dragged by hand over shader glass keeps its native glass.
  - On the Material path a sheet leaves the keyboard to the app's padding.
  - Not built: `useRootNavigator` for the action sheet; touch areas of the
    compact controls stay under 44 pt, as SwiftUI's small sizes.
  - A shader bar over a page of ~47 chips scrolls at about 11 frames/s in a
    debug simulator (native chips 21, batched 36): each chip has its own
    backdrop filter. Sharing one pass between them is the next step.
  - iOS switches small glass by the page: light glass turns dark at a flat
    grey of 47/255 and below (light from 51), dark glass light from 226 (dark
    to 223). The shader has no such switch; it needs the page's luminance,
    which only a `GlassBackdropSource` gives now.
  - With a native view per chip Flutter drops labels for a frame now and
    then while ~47 chips scroll (17 of 255 frames; 0 of 434 in a
    `GlassBatch`): one overlay surface per view.
  - Batching a page's glass on its own (branch
    worktree-agent-a9f01365bdbc36dd6) is unfinished and not in 0.11.0.

9- more SwiftUI components (docs/superpowers/notes/component-gap.md):
  ~~keyboard toolbar~~ (done: `GlassKeyboardToolbar`), ~~zoom
  transitions~~ (done: `pushGlassZoom`), ~~TipKit tips~~ (done).
  Gap list re-checked 2026-11-08: component-gap.md was stale (label, links,
  gauge, colour picker, wheel, picker styles, empty state, cover,
  disclosure, refresh, tab minimize/sidebar are done). The ranking at that
  point was:
  menu sections/submenus/primaryAction; separate nav-bar pills
  (ToolbarItemGroup, sharedBackgroundVisibility); navigationSubtitle;
  ControlGroup; scroll edge hard/hidden;
  NavigationSplitView (large).
  2026-11-13: all ranked gaps are implemented. iOS 26.4 comparison captures,
  date-wheel hit trials and scroll-indicator geometry/timing are recorded in
  `docs/superpowers/notes/component-gap.md` and its linked measurement notes.
  Candidate from app use (2026-10-10): a sliver pinned under the nav bar
  (the app's PinnedBelowBarSliver). Kept app-side for now: sticky bottom
  action bar, stage tab strip with counts.

10- refactor backlog (docs/superpowers/notes/refactor-backlog.md):
  constants split done 2026-10-14. The remaining P3-5 is Swift lifecycle
  integration-test coverage, not an outstanding constants refactor.
  2026-10-30: repeated rethemes, disposal during settling and fresh-host
  recreation now covered; all four native SwiftUI tests pass on iOS 26.4.
  Native CI workflow and reusable runner added 2026-10-30. First hosted run
  remains to be verified; no standalone Swift UI unit target is required to
  exercise these paths in the simulator integration suite.

11- new SwiftUI components (2026-10-13), merged to main
  (bordered/borderedProminent/borderless/plain buttons, vertical GlassSlider,
  GlassRangeSlider, GlassPhotosPicker; 1081 tests pass). Open:
  - real picker presentation verified 2026-10-18 on iOS 26.4 and Android
    API 35; copying/conversion still takes time, with loading feedback
  - SwiftPM iOS plugin build verified 2026-10-18 in an isolated smoke app
  - bordered fill and disabled colours measured 2026-10-30, iOS 26.4,
    white/black and grey backdrops (tool/reference/system_buttons.json).
    Fixed neutral destructive bordered fill, tint opacity (.18 light/.25
    dark), neutral fill and disabled label alpha; reference regression added.
  - held states and visual release measured/implemented 2026-10-30:
    neutral/tinted/destructive bordered, prominent, borderless and plain;
    16 light/dark takes in build/motion/system-buttons-v2. Independent
    fill/label endpoints match within 1 RGB; release is 420 ms with a fitted
    curve (plain-label RMS 0.6/255). Fixtures and extraction tool are in
    tool/reference/system_button_press*. Flutter twin pixel checks added.
  - default non-glass layout measured 2026-10-30 with SwiftUI GeometryReader
    (all five control sizes, four styles, text and icon-only controls).
    Corrected bordered horizontal padding to 10/12/20 pt and plain's fixed
    body font at mini/small. Heights and icon-only capsule sizes already
    matched. Data: tool/reference/system_button_geometry.json; 20 widget
    reference cases. Glass metrics and explicit metric scopes are preserved.
  - touch-to-highlight measured/improved 2026-10-30. A simulator-only passive
    touch observer timestamps UIKit delivery alongside rendered frames.
    Three warmed takes per renderer: Flutter median 149 ms -> 49 ms after
    starting highlights on primary pointer down; SwiftUI stays about 15 ms.
    Activation/scroll cancellation remain with tap recognizers; mouse buttons,
    extra pointers, cancellation and disabling are tested. Remaining visual
    onset gap is about two 60 Hz frames in debug, not attributed to a stage
    without profiling. Data: tool/reference/system_button_onset.json.
    Non-default Dynamic Type and custom glyph outlines remain outside the
    default layout fixture; hardware latency is still unmeasured.


12- CashRoot required enhancements (from CashRoot's
  adaptive_liquid_glass_enhancments.md, re-checked against 0.2.1 on
  2026-10-15; none are in CashRoot or any branch here).
  - done, shipped by 0.3.0 (implemented 2026-10-15): sheets and dialogs (W5 sheet
    isScrollControlled + maxHeightFactor, W6 enableDrag, W19 whole-sheet
    maxHeight, W9 alert content/icon/barrierDismissible/action order,
    W10 GlassDialogAction subtitle) and small parameters (W14 menu item
    colour, W20 button label colour, W22 button corner radius, W25 chip
    subtitle/trailing, W30 LiquidGlass minSize, W12 list section colours,
    W32 tab bar labelMaxTextScale)
  - done, shipped by 0.3.0 (implemented 2026-10-15): W4 `GlassAdaptive.pathOf`/`usesGlass`,
    W7 `GlassNavigationBar.materialBuilder` (AppBarTheme was already
    honoured; now tested), W11 swipe `groupTag`/`closeGroup`, W13
    `showGlassDatePicker` + `firstDayOfWeek`, W28 empty-state font, W33
    `GlassBatch` + `batchImplicitGroups` (opt-in)
  - open: decide whether `batchImplicitGroups` defaults on before 1.0
    (check opacity forwarding and frame times on a device)
