# Native checks

Run `tool/native/run_ios_tests.sh` from any directory. It compiles and runs the
Swift photo-cache filesystem checks, then runs the native glass lifecycle,
batching and system tab-bar integration suites in separate app launches.

Requires macOS, Xcode, Flutter, CocoaPods and an installed iOS 26+ simulator
runtime. By default the runner creates an isolated iPhone 17 Pro simulator
and deletes it on exit, including after a failed test. It prefers iOS 26 when
available. To reuse a booted simulator without deleting it:

```sh
IOS_DEVICE_ID=<simulator-uuid> tool/native/run_ios_tests.sh
```

`.github/workflows/native-ios.yml` runs the same checks for pull requests and
pushes to main on macOS 26, and can also be dispatched manually. A missing
runtime causes a download attempt in CI; the local script instead fails with
an actionable error. Tests never silently skip for a missing runtime.

Simulator checks protect native lifecycle and composition behavior. They do
not replace profile measurements of GPU memory, frame times or picker
conversion performance on physical devices.

## Scroll probe

Glass must move with the page it scrolls in. The probe page scrolls by
itself, native, batched and shader glass in turn, with a bar code that says
which offset Flutter drew; the checker compares each moving frame of a screen
recording with the resting one at the same offset.

```sh
cd example
flutter build ios --simulator --debug -t integration_test/scroll_sync_app.dart
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl io booted recordVideo --codec h264 --force scroll.mp4 &
xcrun simctl launch booted com.aymanomara.adaptiveLiquidGlassExample -twin batch
# Stop the recording when the page goes blank, then:
python3 ../tool/native/scroll_sync.py scroll.mp4 --save out
```

No moving frame may be out of step. The first few resting frames, before iOS
has made the native views, may lack their glass. Two kinds of variant differ:
`lag` is wrong on purpose, and in those with a native view per chip
(`native`, `native-sheet`, `sheet-over-bar`, `bars`) Flutter now and then
drops the labels for a frame, as each view needs an overlay surface of its
own. A `GlassBatch` avoids that. Variants and the page are in
`example/integration_test/scroll_sync_app.dart`; it prints its frame rate and
`SCROLL_SYNC_DONE` to the simulator's log, not to the console.
