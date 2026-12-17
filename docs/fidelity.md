# Fidelity

How the glass and the components were measured against SwiftUI. The
[README](../README.md#how-close-it-is-to-swiftui) has the short version.

## Glass

The shipped glass constants are certified against Apple's SwiftUI
`.glassEffect` on the reference simulator (iPhone 17 Pro, iOS 26.4):

| path | result |
|---|---|
| Shader (iOS < 26, or `mode: shader`) | every scene at SSIM ≥ 0.95 (minimum 0.9525); 59/75 pass the strict bars (SSIM ≥ 0.97 and ΔE ≤ 2.0); median SSIM 0.983, median ΔE 1.19 |
| Native (iOS 26+, the default) | 75/75 at parity with SwiftUI (minimum SSIM 0.9996, maximum ΔE 0.05) |

Over 75 scenes (regular, clear and tinted glass; capsules, circles and
rounded rectangles; photo, text and gradient backgrounds; light and dark;
merged groups): **59/75 scenes pass** the official bars (SSIM ≥ 0.97,
CIEDE2000 ΔE ≤ 2.0), median SSIM 0.9830 / median ΔE 1.19, min SSIM 0.9525,
**0 scenes below SSIM 0.95** on the 75 in-set scenes (baseline
`build/fidelity/g8-3`). Model↔Flutter parity is 75/75.
The full per-scene record, diagnosis and known residuals:
`docs/superpowers/notes/fidelity-status.md`.

Press and morph motion uses SwiftUI's measured springs (press-in, release
and `.bouncy` morph) and a size-dependent press growth. To re-run, follow
`tool/fidelity/README.md`: capture both renderers with
`tool/fidelity/capture.sh build/fidelity/<run>` (setup and options
documented there), then score with
`tool/fidelity/.venv/bin/python tool/fidelity/compare.py build/fidelity/<run>`.

## Components

Every component is measured against its SwiftUI counterpart on the iOS
26.4 simulator, using reference scenes in
`example/ios/Runner/ControlScenes.swift`:
- `tool/reference/measure_components.py` reads the geometry and colours
  into `controls.json`, and `test/reference/` pins the Dart constants to
  it.
- A Flutter twin of each scene (`-twin <scene>`) is scored per component by
  `tool/reference/compare_components.py`, using the fidelity harness's
  measures.

Over 24 component views:

| path | pass | median SSIM | median dE |
|---|---|---|---|
| native glass | 9/24 | 0.960 | 1.11 |
| shader glass | 8/24 | 0.960 | 1.14 |

Passing views: the toggles, slider, toolbar, sheets, stepper and picker
menu. The remaining gaps:
- SF Symbols' weights against CupertinoIcons.
- UIKit's text rendering against Flutter's.
- The popover and menu glass tone.
- The calendar's first weekday, which follows the region.

`GlassChip`, `GlassBadge`, `GlassPageControl` and `GlassProgressIndicator`
are geometry-estimated, not yet measured.
