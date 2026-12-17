# Show HN (draft)

Only post once a live web demo exists. HN readers want to try something.

**Title:** Show HN: Liquid Glass for Flutter that uses SwiftUI's own glass on iOS 26

**URL:** https://github.com/AymanOmara/adaptive_liquid_glass

**First comment:**

I built this because shader-based glass in Flutter never quite matched iOS. On iOS 26 the package draws SwiftUI's own glass behind Flutter content, falls back to a fragment shader on older iOS, and uses Material 3 on Android. I recorded SwiftUI and the package side by side and matched them frame by frame; the README has the comparison GIFs.

The hard part was iOS moving Flutter content that sits over a platform view into an overlay with no backdrop, which makes glass render flat grey. [One sentence on how you handled it.]

Happy to answer questions about the measuring setup or the rendering paths.
