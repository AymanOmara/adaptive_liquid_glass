# LinkedIn post (draft)

[Attach the side-by-side GIF or a short video.]

When Apple introduced Liquid Glass in iOS 26, I wanted Flutter apps to get the real thing, not a look-alike.

So I built adaptive_liquid_glass, an open-source Flutter package. On iOS 26 it uses SwiftUI's own glass behind Flutter content, on older iOS a shader I tuned against SwiftUI recordings, and on Android a proper Material 3 design. App code stays the same on every platform.

What I enjoyed most was the measuring: recording SwiftUI and the package side by side and matching them frame by frame, including right-to-left layouts and dark mode.

It now has [number] components, from tab bars and sheets to date pickers and the text selection menu.

If you build with Flutter, I'd value your feedback:
https://pub.dev/packages/adaptive_liquid_glass

#Flutter #iOS #SwiftUI #OpenSource #MobileDevelopment
