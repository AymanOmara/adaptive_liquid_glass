import Flutter
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import XCTest


@testable import adaptive_liquid_glass

// This demonstrates a simple unit test of the Swift portion of this plugin's implementation.
//
// See https://developer.apple.com/documentation/xctest for more information about using XCTest.

class RunnerTests: XCTestCase {

  func testGetEnvironmentReportsTheSystemVersion() {
    let plugin = AdaptiveLiquidGlassPlugin()

    let call = FlutterMethodCall(methodName: "getEnvironment", arguments: nil)

    let resultExpectation = expectation(description: "result block must be called.")
    plugin.handle(call) { result in
      XCTAssertEqual(
        (result as? [String: Any])?["iosMajorVersion"] as? Int,
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
      resultExpectation.fulfill()
    }
    waitForExpectations(timeout: 1)
  }

}

actor ConcurrencyProbe {
  private(set) var current = 0
  private(set) var peak = 0
  func enter() { current += 1; peak = max(peak, current) }
  func leave() { current -= 1 }
}

final class ImportSchedulingTests: XCTestCase {
  func testLimiterNeverExceedsLimit() async throws {
    let limiter = AsyncLimiter(limit: 3)
    let probe = ConcurrencyProbe()
    try await withThrowingTaskGroup(of: Void.self) { group in
      for _ in 0..<20 {
        group.addTask {
          try await limiter.run {
            await probe.enter()
            try await Task.sleep(nanoseconds: 5_000_000)
            await probe.leave()
          }
        }
      }
      try await group.waitForAll()
    }
    let peak = await probe.peak
    XCTAssertEqual(peak, 3)
  }

  func testCancelledWaiterThrowsAndFreesNoPermit() async throws {
    let limiter = AsyncLimiter(limit: 1)
    try await limiter.acquire()
    let waiter = Task { try await limiter.acquire() }
    try await Task.sleep(nanoseconds: 10_000_000)
    waiter.cancel()
    do {
      try await waiter.value
      XCTFail("expected CancellationError")
    } catch is CancellationError {}
    await limiter.release()
    try await limiter.acquire() // the permit is free again
  }

  func testOrderedResultsRestoreSelectionOrder() {
    var results = OrderedResults<String>(count: 4)
    results.set(2, "c")
    results.set(0, "a")
    results.set(3, "d") // index 1 failed
    XCTAssertEqual(results.inOrder, ["a", "c", "d"])
  }

  func testThrottleAllowsTenPerSecondPlusFinal() {
    var throttle = ProgressThrottle(interval: 0.1)
    XCTAssertTrue(throttle.allow(now: 0, final: false))
    XCTAssertFalse(throttle.allow(now: 0.05, final: false))
    XCTAssertTrue(throttle.allow(now: 0.06, final: true))
    XCTAssertFalse(throttle.allow(now: 0.1, final: false))
    XCTAssertTrue(throttle.allow(now: 0.16, final: false))
  }
}

final class PhotosCopyShareTests: XCTestCase {
  private func share(_ args: [String: Any], video: Bool = false, _ type: UTType = .jpeg) -> Double {
    GlassPhotosPicker.copyShare(isVideo: video, type: type, options: .init(args))
  }

  func testImagesWithoutConversionCopyCoversTheWholeItem() {
    XCTAssertEqual(share([:]), 1.0)
    XCTAssertEqual(share(["compatibleFormat": true], .jpeg), 1.0)
    XCTAssertEqual(share(["compatibleFormat": true], .png), 1.0)
  }

  func testImagesThatConvertSplitCopyAndConversion() {
    XCTAssertEqual(share(["maxWidth": 100]), 0.5)
    XCTAssertEqual(share(["maxHeight": 100]), 0.5)
    XCTAssertEqual(share(["imageQuality": 80]), 0.5)
    XCTAssertEqual(share(["compatibleFormat": true], .heic), 0.5)
    XCTAssertEqual(share(["compatibleFormat": true], .heif), 0.5)
    XCTAssertEqual(share([:], .heic), 1.0)
  }

  /// The codec is unknown before the copy, so compatible videos assume an export.
  func testVideosSplitOnlyWhenCompatible() {
    XCTAssertEqual(share([:], video: true, .movie), 1.0)
    XCTAssertEqual(share(["maxWidth": 100, "imageQuality": 50], video: true, .movie), 1.0)
    XCTAssertEqual(share(["compatibleFormat": true], video: true, .movie), 0.5)
  }
}

final class RisingFractionTests: XCTestCase {
  func testReportsRisesOfAtLeastOnePercentAndNeverFalls() {
    var gate = RisingFraction()
    XCTAssertFalse(gate.allow(0))
    XCTAssertFalse(gate.allow(0.005))
    XCTAssertTrue(gate.allow(0.01))
    XCTAssertFalse(gate.allow(0.015))
    XCTAssertTrue(gate.allow(0.5))
    XCTAssertFalse(gate.allow(0.3)) // out of order: never backwards
    XCTAssertFalse(gate.allow(0.505))
    XCTAssertTrue(gate.allow(0.999))
    XCTAssertTrue(gate.allow(1)) // completion always passes once
    XCTAssertFalse(gate.allow(1))
  }
}

/// Presentation timing for the picker: a dismissal and a new presentation
/// wait out a running transition.
/// Records whether each presentation started while a transition was running.
final class RecordingController: UIViewController {
  private(set) var presentedMidTransition: [Bool] = []

  /// Seconds until a presentation starts, as UIKit takes over a second for
  /// an app's first photo picker.
  var delay: Double = 0

  override func present(
    _ controller: UIViewController, animated: Bool, completion: (() -> Void)? = nil
  ) {
    presentedMidTransition.append(transitionCoordinator != nil)
    if delay == 0 {
      super.present(controller, animated: animated, completion: completion)
      return
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
      super.present(controller, animated: animated, completion: completion)
    }
  }
}

@MainActor
final class PickerPresentationTests: XCTestCase {
  private var window: UIWindow!
  private var root: RecordingController!

  override func setUp() async throws {
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    window = UIWindow(windowScene: try XCTUnwrap(scene))
    root = RecordingController()
    window.rootViewController = root
    window.makeKeyAndVisible()
  }

  override func tearDown() async throws {
    window.isHidden = true
    window = nil
    root = nil
  }

  private func presented(_ controller: UIViewController) async {
    await withCheckedContinuation { done in
      root.present(controller, animated: true) { done.resume() }
    }
  }

  private func waitUntil(_ condition: @escaping () -> Bool) async {
    let deadline = Date().addingTimeInterval(5)
    while !condition() && Date() < deadline {
      try? await Task.sleep(nanoseconds: 20_000_000)
    }
  }

  func testDismissWaitsOutARunningPresentation() async {
    let child = UIViewController()
    root.present(child, animated: true)
    GlassPhotosPicker.dismissWhenSettled(child)
    await waitUntil { self.root.presentedViewController == nil }
    XCTAssertNil(root.presentedViewController)
  }

  func testDismissingAnUnpresentedControllerDoesNothing() {
    GlassPhotosPicker.dismissWhenSettled(nil)
    GlassPhotosPicker.dismissWhenSettled(UIViewController())
    XCTAssertNil(root.presentedViewController)
  }

  func testPresentWaitsForARunningDismissal() async {
    let first = UIViewController()
    await presented(first)
    root.dismiss(animated: true)
    let second = UIViewController()
    XCTAssertNotNil(root.transitionCoordinator)
    GlassPhotosPicker.presentWhenSettled(second, from: root) { false }
    XCTAssertFalse(root.presentedViewController === second)
    await waitUntil { self.root.presentedViewController === second }
    XCTAssertTrue(root.presentedViewController === second)
    // [first] then [second]; [second] only once the dismissal had ended.
    XCTAssertEqual(root.presentedMidTransition, [false, false])
  }

  func testPresentIsSkippedWhenFinishedMeanwhile() async {
    let first = UIViewController()
    await presented(first)
    var dismissed = false
    root.dismiss(animated: true) { dismissed = true }
    var finished = false
    GlassPhotosPicker.presentWhenSettled(UIViewController(), from: root) { finished }
    finished = true // e.g. a cancel while waiting
    await waitUntil { dismissed }
    try? await Task.sleep(nanoseconds: 300_000_000)
    XCTAssertNil(root.presentedViewController)
  }

  func testAPresentationThatReachesTheScreenReportsTrue() async {
    var shown: Bool?
    GlassPhotosPicker.presentWhenSettled(UIViewController(), from: root, unless: { false }) {
      shown = $0
    }
    await waitUntil { shown != nil }
    XCTAssertEqual(shown, true)
  }

  func testAPresentationThatStartsLateReportsTrue() async {
    root.delay = 0.6
    var shown: Bool?
    GlassPhotosPicker.presentWhenSettled(UIViewController(), from: root, unless: { false }) {
      shown = $0
    }
    await waitUntil { shown != nil }
    XCTAssertEqual(shown, true)
  }

  /// Cancelled while UIKit still prepares it: it must not stay on screen.
  func testALatePresentationNoLongerWantedIsDismissed() async {
    root.delay = 0.6
    var finished = false
    var reports = 0
    let late = UIViewController()
    GlassPhotosPicker.presentWhenSettled(late, from: root, unless: { finished }) { _ in
      reports += 1
    }
    try? await Task.sleep(nanoseconds: 200_000_000)
    finished = true
    await waitUntil { self.root.presentedViewController === late }
    XCTAssertTrue(root.presentedViewController === late)
    await waitUntil { self.root.presentedViewController == nil }
    XCTAssertNil(root.presentedViewController)
    XCTAssertEqual(reports, 0)
  }

  /// UIKit drops it with only a log line.
  func testAPresentationFromAWindowlessControllerReportsFalse() async {
    var shown: Bool?
    GlassPhotosPicker.presentWhenSettled(
      UIViewController(), from: UIViewController(), unless: { false }
    ) { shown = $0 }
    await waitUntil { shown != nil }
    XCTAssertEqual(shown, false)
  }
}

/// The session's single reply: sent at once (not after the dismissal) so an
/// immediate re-pick reaches native, whose present waits out the dismissal.
@MainActor
final class PickerReplyTests: XCTestCase {
  private var window: UIWindow!
  private var root: RecordingController!
  private var replies: [Any?] = []
  private var finishes = 0

  override func setUp() async throws {
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
    window = UIWindow(windowScene: try XCTUnwrap(scene))
    root = RecordingController()
    window.rootViewController = root
    window.makeKeyAndVisible()
    replies = []
    finishes = 0
  }

  override func tearDown() async throws {
    window.isHidden = true
    window = nil
    root = nil
  }

  private func waitUntil(_ condition: @escaping () -> Bool) async {
    let deadline = Date().addingTimeInterval(5)
    while !condition() && Date() < deadline {
      try? await Task.sleep(nanoseconds: 20_000_000)
    }
  }

  /// A session attached to a picker shown from [root].
  private func shownSession() async -> (GlassPhotosPicker, PHPickerViewController) {
    let session = GlassPhotosPicker(
      result: { self.replies.append($0) }, options: .init([:]), importName: "import",
      onEvent: nil, onFinish: { self.finishes += 1 })
    let picker = PHPickerViewController(configuration: PHPickerConfiguration())
    session.attach(picker)
    await withCheckedContinuation { done in
      root.present(picker, animated: true) { done.resume() }
    }
    return (session, picker)
  }

  private func assertSingleEmptyReply(cancelled: Bool, file: StaticString = #filePath, line: UInt = #line) {
    XCTAssertEqual(replies.count, 1, file: file, line: line)
    XCTAssertEqual(finishes, 1, file: file, line: line)
    let reply = replies.first as? [String: Any]
    XCTAssertEqual((reply?["items"] as? [Any])?.count, 0, file: file, line: line)
    XCTAssertEqual(reply?["dropped"] as? Int, 0, file: file, line: line)
    XCTAssertEqual(reply?["cancelled"] as? Bool, cancelled, file: file, line: line)
  }

  func testAttachWatchesTheSheetForASwipeDismissal() async {
    let (session, picker) = await shownSession()
    XCTAssertTrue(picker.delegate === session)
    XCTAssertTrue(picker.presentationController?.delegate === session)
  }

  func testThePickersCancelRepliesAtOnceAndDismisses() async {
    let (session, picker) = await shownSession()
    session.picker(picker, didFinishPicking: [])
    assertSingleEmptyReply(cancelled: false)
    await waitUntil { self.root.presentedViewController == nil }
    XCTAssertNil(root.presentedViewController)
  }

  func testCancelWhileTheSheetShowsRepliesAtOnceAndDismisses() async {
    let (session, picker) = await shownSession()
    session.cancel()
    assertSingleEmptyReply(cancelled: true)
    // The delegate's own callback, if it still comes, does not reply again.
    session.picker(picker, didFinishPicking: [])
    session.cancel()
    assertSingleEmptyReply(cancelled: true)
    await waitUntil { self.root.presentedViewController == nil }
    XCTAssertNil(root.presentedViewController)
  }

  func testASwipeDismissalRepliesLikeThePickersCancelOnce() async throws {
    let (session, picker) = await shownSession()
    let sheet = try XCTUnwrap(picker.presentationController)
    root.dismiss(animated: false) // the sheet is gone, as after a swipe
    session.presentationControllerDidDismiss(sheet)
    assertSingleEmptyReply(cancelled: false)
    session.picker(picker, didFinishPicking: [])
    session.cancel()
    session.presentationControllerDidDismiss(sheet)
    assertSingleEmptyReply(cancelled: false)
  }

  /// A picker presented the way `pickPhotos` does, on screen.
  private func pickedSession() async throws -> GlassPhotosPicker {
    let session = try XCTUnwrap(
      GlassPhotosPicker.present(
        arguments: nil, result: { self.replies.append($0) }, importName: "import",
        onEvent: nil, onFinish: { self.finishes += 1 }))
    await waitUntil { session.shown && self.root.transitionCoordinator == nil }
    XCTAssertTrue(session.shown)
    XCTAssertTrue(root.presentedViewController is PHPickerViewController)
    return session
  }

  /// No delegate hears of a dismissal by the app: the next `pickPhotos` asks
  /// `answerIfGone`, which must also work while something holds the picker.
  func testADismissalByTheAppIsAnsweredOnceByTheNextPick() async throws {
    let session = try await pickedSession()
    let held = try XCTUnwrap(root.presentedViewController)
    session.answerIfGone() // still on screen
    XCTAssertEqual(replies.count, 0)
    root.dismiss(animated: false)
    await waitUntil { held.presentingViewController == nil }
    session.answerIfGone()
    assertSingleEmptyReply(cancelled: false)
    session.answerIfGone()
    session.cancel()
    assertSingleEmptyReply(cancelled: false)
  }

  /// Nobody asks again: the picker's release answers.
  func testADismissalByTheAppIsAnsweredOnceThePickerIsReleased() async throws {
    let session = try await pickedSession()
    root.dismiss(animated: false)
    await waitUntil { !self.replies.isEmpty }
    assertSingleEmptyReply(cancelled: false)
    session.answerIfGone()
    assertSingleEmptyReply(cancelled: false)
  }

  func testARePickRightAfterCancelPresentsOnceTheDismissalEnds() async {
    let (session, picker) = await shownSession()
    session.picker(picker, didFinishPicking: [])
    XCTAssertEqual(replies.count, 1)
    // Dart re-picks on the reply, while the first sheet is still leaving.
    XCTAssertNotNil(root.transitionCoordinator)
    let second = UIViewController()
    GlassPhotosPicker.presentWhenSettled(second, from: root) { false }
    await waitUntil { self.root.presentedViewController === second }
    XCTAssertTrue(root.presentedViewController === second)
    XCTAssertEqual(root.presentedMidTransition, [false, false])
  }
}

/// A provider whose load never calls back by itself, even when cancelled.
private final class StalledProvider: NSItemProvider, @unchecked Sendable {
  private(set) var completion: ((URL?, Error?) -> Void)?
  var onLoad: (() -> Void)?

  override func loadFileRepresentation(
    forTypeIdentifier typeIdentifier: String,
    completionHandler: @escaping (URL?, Error?) -> Void
  ) -> Progress {
    completion = completionHandler
    onLoad?()
    return Progress(totalUnitCount: 1)
  }
}

final class StalledImportTests: XCTestCase {
  private func copies() -> Set<String> {
    Set((try? FileManager.default.contentsOfDirectory(atPath: GlassPhotosPicker.directory.path)) ?? [])
  }

  func testCancelDuringAStalledLoadEndsTheImport() async throws {
    let provider = StalledProvider()
    provider.registerFileRepresentation(
      forTypeIdentifier: UTType.jpeg.identifier, fileOptions: [], visibility: .all
    ) { _ in nil }
    let loading = expectation(description: "the load started")
    provider.onLoad = { loading.fulfill() }
    let before = copies()

    let ended = expectation(description: "the import ended")
    let task = Task {
      defer { ended.fulfill() }
      do {
        _ = try await GlassPhotosPicker.importItem(
          provider, index: 0, options: .init([:]), limits: .init()
        ) { _ in }
        XCTFail("expected CancellationError")
      } catch {
        XCTAssertTrue(error is CancellationError, "\(error)")
      }
    }
    await fulfillment(of: [loading], timeout: 5)
    task.cancel()
    await fulfillment(of: [ended], timeout: 5)

    // A callback that still comes is ignored: no second resume, no copy.
    let late = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString + ".jpg")
    try Data([0]).write(to: late)
    defer { try? FileManager.default.removeItem(at: late) }
    try XCTUnwrap(provider.completion)(late, nil)
    XCTAssertEqual(copies(), before)
  }
}

@MainActor
final class NativeGlassUpdateTests: XCTestCase {
  private func wait(_ seconds: Double) async {
    try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
  }

  @available(iOS 26.0, *)
  private func payload(x: Double) -> [String: Any] {
    [
      "spacing": 8.0, "dark": false,
      "shapes": [["id": 1, "x": x, "y": 24.0, "w": 120.0, "h": 50.0, "radius": 25.0] as [String: Any]],
    ]
  }

  /// What a scroll sends for a shape that stays put in its view: its global
  /// position less the view's, a few 1e-14 off.
  func testRoundingNoiseDoesNotRepublishTheModel() throws {
    guard #available(iOS 26.0, *) else { throw XCTSkip("native glass needs iOS 26") }
    let root = GlassRootView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
    let glass = SwiftUIGlass(root: root)
    func count(_ key: String) -> Int { glass.debugState()[key] as? Int ?? -1 }
    glass.apply(payload(x: 37))
    let first = count("publishes")
    XCTAssertGreaterThan(first, 0)

    let noisy = (0..<200).map { i -> Double in
      let scrolled = 500 + Double(i) * 0.7310001
      return (37 + scrolled) - scrolled
    }
    XCTAssertTrue(noisy.contains { $0 != 37 }, "the offsets make no noise")
    for x in noisy { glass.apply(payload(x: x)) }
    XCTAssertEqual(count("pushes"), 201)
    XCTAssertEqual(count("publishes"), first)

    glass.apply(payload(x: 37.25)) // a real move still gets through
    XCTAssertEqual(count("publishes"), first + 1)
  }

  func testTheSettleWaitRestartsWhenTheViewLeavesTheWindow() async throws {
    let scene = try XCTUnwrap(
      UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
    let window = UIWindow(windowScene: scene)
    let parent = UIViewController()
    window.rootViewController = parent
    window.makeKeyAndVisible()
    defer { window.isHidden = true }

    let root = GlassRootView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
    var settled = 0
    root.onSettled = { settled += 1 }
    parent.view.addSubview(root)
    root.removeFromSuperview() // before the first display frame
    await wait(0.5)
    XCTAssertEqual(settled, 0, "frames off screen were counted")

    parent.view.addSubview(root)
    await wait(0.5)
    XCTAssertEqual(settled, 1)
    XCTAssertEqual(root.settledCount, 1)
  }
}

final class PrivacyManifestTests: XCTestCase {
  /// CocoaPods and SwiftPM bundle it under different names, so search.
  func testTheBuiltAppCarriesThePluginsManifest() throws {
    let roots = [Bundle(for: AdaptiveLiquidGlassPlugin.self), Bundle.main].map(\.bundleURL)
    let manifests = roots.flatMap { root -> [URL] in
      let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
      return (files?.allObjects as? [URL] ?? []).filter {
        $0.lastPathComponent == "PrivacyInfo.xcprivacy"
          && $0.deletingLastPathComponent().lastPathComponent.hasPrefix("adaptive_liquid_glass")
      }
    }
    let url = try XCTUnwrap(manifests.first, "no manifest in the built app")
    let plist = try XCTUnwrap(
      PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        as? [String: Any])
    let apis = try XCTUnwrap(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
    let bootTime = apis.first {
      $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategorySystemBootTime"
    }
    XCTAssertEqual(bootTime?["NSPrivacyAccessedAPITypeReasons"] as? [String], ["35F9.1"])
    XCTAssertEqual(plist["NSPrivacyTracking"] as? Bool, false)
  }
}
