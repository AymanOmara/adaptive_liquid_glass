# Known limitations

Moved here from the README, which keeps a short list.

Implementation work and measurement criteria for these limits are tracked in
[TODO.md](../TODO.md). Platform restrictions remain documented here even when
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
- **Small shader glass keeps the app's appearance:** over a page darker than
  about 19 % grey, iOS 26.4 draws small light glass (up to 64 pt) dark, and
  over one lighter than about 88 % it draws small dark glass light. Shader
  glass stays light or dark as the app is. Native glass on iOS 26 switches by
  itself. In between, small untinted light glass is within 2/255 of SwiftUI over flat
  greys and 3/255 over photos and text.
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
