# LinkedIn post — adaptive_liquid_glass 0.8.0

## Post text

I measured Apple's Liquid Glass against SwiftUI, pixel by pixel, and brought it to Flutter. 🫧

adaptive_liquid_glass is now at 0.8.0: 90+ iOS 26 components behind one adaptive API. Your app code never branches on platform.

🍎 iOS 26+: SwiftUI's own Liquid Glass, pixel-identical to a SwiftUI app
📱 Older iOS: a fragment-shader glass tuned to match it (every scene SSIM ≥ 0.95)
🤖 Android: Material 3 surfaces from your Theme, with no glass code running
↔️ RTL-safe throughout

What's inside:
• Tab bar with the morphing lens, recorded side by side with SwiftUI's TabView
• Buttons, toggles, sliders, steppers, segmented controls
• Sheets, alerts, action sheets, popovers, menus, context menus, toasts
• Text fields, search, date/wheel/color/photos pickers
• Lists, sidebars, chips, badges, gauges, tips, empty states
• New in 0.8.0: GlassBottomActionBar, plus migration to material_ui / cupertino_ui

Every component is measured against its SwiftUI twin on the iOS 26.4 simulator, and the numbers are in the README.

📦 pub.dev: https://pub.dev/packages/adaptive_liquid_glass
💻 GitHub: https://github.com/AymanOmara/adaptive_liquid_glass
📝 How it was built: https://medium.com/@aymanomara55/i-measured-apples-liquid-glass-against-swiftui-pixel-by-pixel-and-brought-it-to-flutter-3ba425455f63

Feedback, issues and stars are all welcome 🙏

#Flutter #FlutterDev #iOS26 #LiquidGlass #SwiftUI #Dart #MobileDevelopment #OpenSource

## Media (in this order)

LinkedIn allows one video or up to 20 images, not both. Two options:

**A — video post (more reach):** `screenshots/tabbar-compare.mp4`, the side-by-side with SwiftUI. Mention the GIF gallery in the first comment.

**B — image carousel (re-captured for 0.8.0):**
1. `screenshots/gallery/dark-0.jpg` (the hook)
2. `screenshots/gallery/light-0.jpg`
3. `screenshots/components/tab-bar-photo.png`
4. `screenshots/gallery/overlay-sheet-dark.jpg`
5. `screenshots/gallery/overlay-alert-dark.jpg`
6. `screenshots/components/controls.png`
7. `screenshots/components/date-picker.png`
8. `screenshots/components/sidebar-list.png`
9. `screenshots/components/gauge.png`
10. `screenshots/components/tips.png`

More per-component shots: `screenshots/components/` (36 files).
