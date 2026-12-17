# X / Bluesky thread (draft)

Attach media where marked. Keep each post under the length limit.

1/ [GIF: SwiftUI TabView vs GlassTabBar side by side]
Liquid Glass in Flutter that is SwiftUI's own glass on iOS 26, not an imitation. Top row is SwiftUI, then my package. #FlutterDev

2/ adaptive_liquid_glass picks the renderer for you:
iOS 26+: SwiftUI's glass
Older iOS: a shader tuned against SwiftUI
Android: Material 3
One API, no platform checks in your code.

3/ [screenshot: components in light and dark]
Tab bar, toolbar, sheets, menus, sliders, toggles, date pickers, search and more. RTL-safe, dark mode, VoiceOver.

4/ How I measured it, frame by frame against SwiftUI:
https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63

5/ pub.dev: https://pub.dev/packages/adaptive_liquid_glass
GitHub: https://github.com/AymanOmara/adaptive_liquid_glass
Feedback very welcome.
