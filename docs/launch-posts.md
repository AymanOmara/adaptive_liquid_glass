# Reddit and X posts — adaptive_liquid_glass 0.9.2

## Reddit — r/FlutterDev

Post on Wednesday 6 January 2027, about 8 am US Eastern. Upload
`screenshots/tabbar-compare.mp4` as the post's video, then add the text below
as the first comment, or use a text post with the GIF link.
Flair: Plugin.

**Title**

I measured Apple's Liquid Glass against SwiftUI pixel by pixel and rebuilt it in Flutter (SwiftUI's tab bar is on top, the two Flutter versions are below it)

**Body**

When iOS 26 shipped, the glass packages I tried looked nice but didn't look
like iOS. So I built each component twice, once in SwiftUI and once in
Flutter, ran both on the same simulator, and compared screenshots and screen
recordings frame by frame until they matched.

How it works:

- **iOS 26 and later:** SwiftUI's own Liquid Glass, in platform views behind your widgets.
- **iOS 15 to 25:** a fragment shader tuned against SwiftUI (similarity ≥ 0.95 on every measured scene).
- **Android, web and desktop:** plain Material 3. No glass code runs unless you opt in.

One API, so your code never checks the platform. There are 90+ components
so far: tab bar, sheets, alerts, menus, pickers, sliders, toasts and more.

What doesn't work yet (full list in the README):

- Custom tab bars use the Flutter renderer. The native lens lacks the stock bar's refracted rim, which needs a private iOS view.
- The iOS look on Android needs Impeller. Without it, glass falls back to a frosted blur.
- It's tested on iOS 26.4 only. iOS 27 hasn't been tested yet.

- pub.dev: https://pub.dev/packages/adaptive_liquid_glass
- GitHub: https://github.com/AymanOmara/adaptive_liquid_glass
- How I measured it: https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63

I'd like feedback, especially on components that still feel wrong next to
the real thing. Which one should I do next?

## X (Twitter) — thread

Post on Tuesday 5 January 2027 with LinkedIn. Attach
`docs/linkedin-0.9.2.mp4` to tweet 1 and `screenshots/components-demo.mp4`
to tweet 3.

**1/**
One of these tab bars is SwiftUI on iOS 26. The other two are Flutter.

Can you tell which? 👇

#FlutterDev #iOS26 #LiquidGlass

**2/**
adaptive_liquid_glass gives Flutter apps the iOS 26 look:

→ iOS 26: Apple's real Liquid Glass
→ iOS 15–25: a shader tuned against SwiftUI
→ Android: Material 3

One API. Your app never checks the platform.

**3/**
90+ components: tab bar, sheets, alerts, menus, sliders, toasts…

Every tap in this video is real, including the switch from light to dark.

**4/**
I built every component twice, once in SwiftUI and once in Flutter, and
compared them pixel by pixel until they matched.

How I measured it: https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63

**5/**
It's free and open source:
📦 https://pub.dev/packages/adaptive_liquid_glass
💻 https://github.com/AymanOmara/adaptive_liquid_glass

Reposts help a lot 🙏 @FlutterDev

## Bluesky

Use the X thread as it is. Leave out the @FlutterDev tag and use #FlutterDev.
