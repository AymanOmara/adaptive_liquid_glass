# r/FlutterDev post (draft)

Fill in the bracketed parts before posting. Add the side-by-side GIF as
the post's image, then the text below.

**Title:**
I measured my Flutter Liquid Glass widgets against SwiftUI frame by frame. On iOS 26 they now use SwiftUI's own glass.

**Body:**

Hi all. For the last few months I've been building adaptive_liquid_glass, a set of iOS 26 Liquid Glass widgets for Flutter, and I wanted to share how I approached matching iOS.

Most glass packages draw their own glass with a shader, which gets close but never quite matches. I took a different route:

- On iOS 26 and newer, the glass is SwiftUI's own, drawn behind your Flutter content.
- On older iOS it falls back to a fragment shader I tuned against SwiftUI recordings.
- On Android it is plain Material 3, so Android users get an Android app. [After the next release: the same on web and desktop.]

The GIF shows SwiftUI's own TabView on top, then my GlassTabBar in native mode, then in shader mode, recorded on iOS 26.4 and lined up on the gesture.

It has [number] widgets so far: tab bar, toolbar, sheets, menus, sliders, toggles, date pickers, search, a text selection menu and more, all RTL-safe and with dark mode.

Some things that surprised me while measuring:

- [one real finding, for example the light angle is not mirrored in RTL on iOS]
- [one real finding, for example how iOS moves content over platform views into an overlay]

Package: https://pub.dev/packages/adaptive_liquid_glass
Code: https://github.com/AymanOmara/adaptive_liquid_glass
Write-up: https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63
[Live demo: link once hosted]

I'd love feedback, especially from anyone shipping glass on real devices: what's missing, and where does it not look right?
