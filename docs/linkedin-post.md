# LinkedIn post — adaptive_liquid_glass 0.9.2

## Media

Two posts, about a week apart (LinkedIn takes one video per post):

1. This post: `docs/linkedin-0.9.2.mp4` (1080×1350, silent). It opens on the
   showcase, then shows the tab bar: SwiftUI on top, the two Flutter versions under it.
2. Follow-up post: `docs/linkedin-0.9.2-demo.mp4` (1080×1350, 20 s, captioned for
   muted autoplay). Real taps on one iPhone, switching from light to dark live.

## Post text

Can you tell which tab bar is SwiftUI? 👇

One of the three in the video is Apple's own. The other two are Flutter.

When iOS 26 shipped Liquid Glass, every Flutter app I opened suddenly looked a
generation old. The existing glass packages looked nice, but none of them
looked like iOS.

So I stopped eyeballing it and started measuring.

I built each component twice, once in SwiftUI and once in Flutter, ran both on
the same simulator, and compared screenshots pixel by pixel until they matched.

The result is adaptive_liquid_glass:

→ iOS 26: Apple's real Liquid Glass, pixel-identical to SwiftUI
→ Older iOS: a shader tuned to match it (similarity ≥ 0.95 on every scene)
→ Android: plain Material 3, no glass code running

One API. Your app never checks the platform.

90+ components so far: tab bars, sheets, alerts, pickers, menus, lists, toasts…

It's free and open source. Links in the first comment.

What's the one iOS component you'd want next? I'm picking the next release from the replies.

#Flutter #FlutterDev #iOS26 #LiquidGlass #OpenSource

## First comment (post it right after publishing)

📦 pub.dev: https://pub.dev/packages/adaptive_liquid_glass
💻 GitHub: https://github.com/AymanOmara/adaptive_liquid_glass
📝 How I measured it: https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63
💜 If it saves you time, sponsor it: https://github.com/sponsors/AymanOmara
🛠 I'm open to Flutter iOS work. DM me if your app needs to feel native on iOS 26.

(Turn on GitHub Sponsors and add `.github/FUNDING.yml` before posting the sponsor link.)

## Follow-up post (about a week later, with the demo video)

Same Flutter code. Light to dark, live. 👇

Every tap in this video is real: switches, sliders, segments, the tab bar,
an alert and a sheet, all from adaptive_liquid_glass.

On iOS 26 it's Apple's own Liquid Glass. On older iPhones it's a shader tuned
to match. On Android it's Material 3.

Which screen in your app would you rebuild with it first?

#Flutter #FlutterDev #iOS26 #LiquidGlass #OpenSource

First comment: the same links as above.

## Why this version should land better than the 0.8.0 post

- The first line is a question, so it shows above "…see more" and invites a guess.
- Links go in the first comment; LinkedIn shows fewer people posts with links in the body.
- A short story instead of a feature list, and 5 hashtags instead of 8.
- It ends on a question people can answer in one word, which drives comments.
- Post Tue–Thu, 8–10 am in your audience's time zone, and reply to every comment in the first hour.
