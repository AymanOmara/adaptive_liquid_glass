import Combine
import Flutter
import SwiftUI
import UIKit

/// Creates `adaptive_liquid_glass/native_glass` platform views.
final class GlassViewFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    GlassPlatformView(
      frame: frame, viewId: viewId,
      args: args as? [String: Any] ?? [:], messenger: messenger)
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }
}

/// SwiftUI's own Liquid Glass for a Flutter `GlassGroup`: a
/// `UIHostingController` whose root is one `GlassEffectContainer` holding a
/// `.glassEffect(_:in:)` view per shape. Shapes arrive in view-local points
/// through `setShapes`; Flutter drives the geometry every frame, so updates
/// apply without animation. Below iOS 26 the view stays empty (Dart never
/// asks for it there).
final class GlassPlatformView: NSObject, FlutterPlatformView {
  private let root: GlassRootView
  private let channel: FlutterMethodChannel
  /// `SwiftUIGlass` on iOS 26+ (stored untyped for the availability check).
  private var glass: AnyObject?

  init(frame: CGRect, viewId: Int64, args: [String: Any], messenger: FlutterBinaryMessenger) {
    root = GlassRootView(frame: frame)
    root.backgroundColor = .clear
    root.isUserInteractionEnabled = false
    channel = FlutterMethodChannel(
      name: "adaptive_liquid_glass/native_glass_\(viewId)", binaryMessenger: messenger)
    super.init()
    if #available(iOS 26.0, *) {
      let g = SwiftUIGlass(root: root)
      root.onSettled = { [weak g] in g?.show() }
      root.onWindowChange = { [weak g] in g?.windowChanged() }
      glass = g
    }
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setShapes":
        guard let a = call.arguments as? [String: Any] else {
          result(FlutterError(code: "bad-args", message: "setShapes needs a map", details: nil))
          return
        }
        self?.apply(a)
        result(nil)
      case "debugState":
        // Test hook, not API: the example's integration tests ask what
        // SwiftUI is drawing. The package's Dart code never calls it.
        result(self?.debugState())
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    apply(args)
  }

  deinit {
    channel.setMethodCallHandler(nil)
  }

  func view() -> UIView { root }

  private func apply(_ args: [String: Any]) {
    guard #available(iOS 26.0, *) else { return }
    (glass as? SwiftUIGlass)?.apply(args)
  }

  private func debugState() -> [String: Any] {
    var state: [String: Any] = [
      "bounds": [root.bounds.width, root.bounds.height],
      "interactive": root.isUserInteractionEnabled,
      "settled": root.settledCount,
    ]
    if #available(iOS 26.0, *), let g = glass as? SwiftUIGlass {
      state.merge(g.debugState()) { $1 }
    }
    return state
  }
}

/// Rounds a pushed coordinate to 1/1024 pt. Dart subtracts the view's global
/// position from the shape's, so while both scroll the same place comes out
/// a few 1e-14 apart each frame; compared exactly, that would redraw the
/// glass on every frame of a scroll that moved nothing inside the view.
private func snapped(_ v: Double) -> Double { (v * 1024).rounded() / 1024 }

/// One shape of a `setShapes` payload.
@available(iOS 26.0, *)
struct GlassSpec: Identifiable, Equatable {
  let id: Int
  let frame: CGRect
  let radius: Double
  let capsule: Bool
  let clear: Bool
  let tint: Int?
  let interactive: Bool
  /// Shapes with the same union index merge (`glassEffectUnion`).
  let union: Int?
  /// System fills drawn as the glass's own content (vibrant, as iOS 26's
  /// tab bar pill), in points relative to the shape.
  let fills: [GlassFill]
  /// Glyph masks drawn as the glass's own content (`GlassContentGlyphs`),
  /// in points relative to the shape.
  let glyphs: [GlassGlyph]
  /// The press's light (`glow`: x, y in points relative to the shape, the
  /// Gaussian's peak and σ, the lift over the whole shape, and optionally
  /// the saturation the pressed glass takes on and its frost); nil at rest.
  let glow: GlassGlow?
  /// Opacity of the Flutter ancestors between the shape and a batch's view
  /// (`GlassBatch`); 1 when Dart sends none.
  let opacity: Double

  /// [fallbackId] (the payload index) is used only when Dart sends no `id`.
  /// [masks] holds the glyph masks received so far, by key.
  init(fallbackId: Int, _ s: [String: Any], masks: [Int: UIImage] = [:]) {
    id = s["id"] as? Int ?? fallbackId
    frame = CGRect(
      x: snapped(s["x"] as? Double ?? 0), y: snapped(s["y"] as? Double ?? 0),
      width: snapped(s["w"] as? Double ?? 0), height: snapped(s["h"] as? Double ?? 0))
    radius = snapped(s["radius"] as? Double ?? 0)
    capsule = s["capsule"] as? Bool ?? false
    clear = (s["variant"] as? Int ?? 0) == 1
    tint = s["tint"] as? Int
    interactive = s["interactive"] as? Bool ?? false
    union = s["union"] as? Int
    opacity = s["opacity"] as? Double ?? 1
    if let g = s["glow"] as? [Double], g.count >= 5, g[3] > 0 {
      glow = GlassGlow(
        center: CGPoint(x: snapped(g[0]), y: snapped(g[1])), peak: g[2], sigma: g[3], lift: g[4],
        saturation: g.count > 5 ? g[5] : 1, frost: g.count > 7 ? g[6] : 0,
        frostWhite: g.count > 7 ? g[7] : 1)
    } else {
      glow = nil
    }
    // Explicit types throughout: older Swift compilers (Xcode 26 on CI)
    // time out inferring these closures.
    let f: [Double] = (s["fills"] as? [Double]) ?? []
    var parsedFills: [GlassFill] = []
    var k = 0
    while k + 5 < f.count {
      let frame = CGRect(
        x: snapped(f[k]), y: snapped(f[k + 1]),
        width: snapped(f[k + 2]), height: snapped(f[k + 3]))
      let style: Int = Int(f[k + 5])
      parsedFills.append(
        GlassFill(id: parsedFills.count, frame: frame, opacity: f[k + 4], style: style))
      k += 6
    }
    fills = parsedFills
    let g: [Double] = (s["glyphs"] as? [Double]) ?? []
    var parsedGlyphs: [GlassGlyph] = []
    k = 0
    while k + 8 < g.count {
      let key: Int = Int(g[k + 4])
      if let image: UIImage = masks[key] {
        let frame = CGRect(
          x: snapped(g[k]), y: snapped(g[k + 1]),
          width: snapped(g[k + 2]), height: snapped(g[k + 3]))
        let color: Int = Int(g[k + 5])
        let vibrant: Bool = g[k + 8] != 0
        parsedGlyphs.append(
          GlassGlyph(
            frame: frame, key: key, color: color, gain: g[k + 6],
            reference: g[k + 7], vibrant: vibrant, image: image))
      }
      k += 9
    }
    glyphs = parsedGlyphs
  }
}

/// The light of a pressed `.interactive()` shape, which SwiftUI draws only
/// under its own touches: white added over the whole shape ([lift]) and
/// under the finger, fading as a Gaussian of [sigma] points ([peak]), and
/// the glass's colours made more saturated ([saturation], 1 for none);
/// small shapes are also mixed toward the grey [frostWhite] ([frost], 0
/// for none).
@available(iOS 26.0, *)
struct GlassGlow: Equatable {
  let center: CGPoint
  let peak: Double
  let sigma: Double
  let lift: Double
  let saturation: Double
  let frost: Double
  let frostWhite: Double

  /// Out to 3σ, where the Gaussian is 1% of its peak.
  var reach: Double { sigma * 3 }

  /// The Gaussian over a shape of [size], centred on the finger.
  func gradient(in size: CGSize) -> RadialGradient {
    let steps = 16
    let stops = (0...steps).map { i -> Gradient.Stop in
      let t = Double(i) / Double(steps)
      let r = t * 3
      return Gradient.Stop(
        color: Color.white.opacity(peak * exp(-r * r / 2)), location: t)
    }
    return RadialGradient(
      gradient: Gradient(stops: stops),
      center: UnitPoint(
        x: size.width > 0 ? center.x / size.width : 0.5,
        y: size.height > 0 ? center.y / size.height : 0.5),
      startRadius: 0, endRadius: reach)
  }
}

/// A capsule of a system fill inside a glass shape (`GlassContentFill`).
@available(iOS 26.0, *)
struct GlassFill: Identifiable, Equatable {
  let id: Int
  let frame: CGRect
  let opacity: Double
  /// 0 `.fill`, 1 `.fill.secondary`, 2 `.fill.tertiary`, 3 `.fill.quaternary`,
  /// 4 white added (`.plusLighter`), 5 black subtracted (`.plusDarker`),
  /// 6 a 1-pt white ring along the capsule, added.
  let style: Int

  var shapeStyle: AnyShapeStyle {
    switch style {
    case 0: AnyShapeStyle(.fill)
    case 1: AnyShapeStyle(.fill.secondary)
    case 3: AnyShapeStyle(.fill.quaternary)
    case 4: AnyShapeStyle(Color.white)
    case 5: AnyShapeStyle(Color.black)
    default: AnyShapeStyle(.fill.tertiary)
    }
  }

  var blendMode: BlendMode {
    switch style {
    case 4, 6: .plusLighter
    case 5: .plusDarker
    default: .normal
    }
  }
}

/// Glyphs inside a glass shape (`GlassContentGlyphs`): a coverage mask
/// filled with [color] moved towards the glass beneath,
/// `color + gain × (glass − reference)` per channel, as iOS 26's tab bar
/// draws its selected tab.
@available(iOS 26.0, *)
struct GlassGlyph: Identifiable, Equatable {
  var id: Int { key }
  let frame: CGRect
  /// The mask's key: a new mask has a new key.
  let key: Int
  /// ARGB.
  let color: Int
  let gain: Double
  let reference: Double
  /// Whether the glyphs take the glass's chroma at [color]'s level, as iOS
  /// 26 draws untinted tab labels (see [layers]).
  let vibrant: Bool
  let image: UIImage

  static func == (a: GlassGlyph, b: GlassGlyph) -> Bool {
    a.frame == b.frame && a.key == b.key && a.color == b.color
      && a.gain == b.gain && a.reference == b.reference
      && a.vibrant == b.vibrant
  }

  /// The layers that make the formula from the glass beneath, in order:
  /// [color] over it at `1 − gain` leaves `gain × glass` plus a constant
  /// of at most `1 − gain`; plus-lighter adds what is above that, plus-
  /// darker takes away what is below zero. Vibrant, the glass is first set
  /// to luminosity [reference] and scaled by [gain], then offset the same
  /// way.
  var layers: [(color: Color, opacity: Double, blend: BlendMode)] {
    let c = [16, 8, 0].map { Double((color >> $0) & 0xFF) / 255 }
    let o = c.map { $0 - gain * reference }
    var out: [(color: Color, opacity: Double, blend: BlendMode)] = []
    if vibrant {
      // A dark luminosity would clip the glass's chroma (in linear light).
      out.append((Color(white: reference), 1, .luminosity))
      if gain < 1 { out.append((Color(white: gain), 1, .multiply)) }
    }
    let keep = vibrant ? 0 : 1 - gain
    if keep > 0 {
      let a = o.map { min(max($0 / keep, 0), 1) }
      out.append((Color(red: a[0], green: a[1], blue: a[2]), keep, .normal))
    }
    let up = o.map { max($0 - keep, 0) }
    if up.contains(where: { $0 > 0 }) {
      out.append((Color(red: up[0], green: up[1], blue: up[2]), 1, .plusLighter))
    }
    let down = o.map { 1 + min($0, 0) }
    if down.contains(where: { $0 < 1 }) {
      out.append(
        (Color(red: down[0], green: down[1], blue: down[2]), 1, .plusDarker))
    }
    return out
  }

  /// A template image of one byte of coverage per pixel ([bytes], row by
  /// row) at the screen's [scale].
  static func mask(
    _ bytes: Data, width: Int, height: Int, scale: CGFloat
  ) -> UIImage? {
    guard width > 0, height > 0, bytes.count >= width * height else {
      return nil
    }
    // Premultiplied white of the mask's coverage: a template image reads
    // only its alpha.
    var rgba = Data(count: width * height * 4)
    rgba.withUnsafeMutableBytes { (out: UnsafeMutableRawBufferPointer) in
      bytes.withUnsafeBytes { (a: UnsafeRawBufferPointer) in
        for i in 0..<(width * height) {
          let v = a[i]
          out[i * 4] = v
          out[i * 4 + 1] = v
          out[i * 4 + 2] = v
          out[i * 4 + 3] = v
        }
      }
    }
    guard let provider = CGDataProvider(data: rgba as CFData),
      let cg = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo(
          rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
        provider: provider, decode: nil, shouldInterpolate: true,
        intent: .defaultIntent)
    else { return nil }
    return UIImage(cgImage: cg, scale: scale, orientation: .up)
      .withRenderingMode(.alwaysTemplate)
  }
}

@available(iOS 26.0, *)
final class GlassModel: ObservableObject {
  @Published var spacing: Double = 0
  @Published var dark = false
  @Published var shapes: [GlassSpec] = []
  /// False until the view has been on screen for a few frames.
  @Published var visible = false
  /// Bumped when `dark` changes after the first draw: the container is
  /// rebuilt (`.id`), since Apple's glass keeps the look it first drew with.
  @Published var generation = 0
}

/// The group's glass, drawn the way the SwiftUI reference host draws it.
@available(iOS 26.0, *)
struct GlassHostView: View {
  @ObservedObject var model: GlassModel
  @Namespace private var unions

  var body: some View {
    GlassEffectContainer(spacing: model.spacing) {
      ZStack(alignment: .topLeading) {
        if model.visible {
          ForEach(model.shapes) { GlassShapeView(spec: $0, unions: unions).equatable() }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
    // The press's saturation. The container draws its glass itself, so a
    // shape's own `.saturation` does nothing; here it would reach every
    // shape, so it applies only while all of them are pressed.
    .saturation(pressSaturation)
    .id(model.generation)
    .ignoresSafeArea()
    // The Flutter side's platform brightness, like the shader path; UIKit
    // traits would follow the system instead of the app.
    .environment(\.colorScheme, model.dark ? .dark : .light)
  }

  private var pressSaturation: Double {
    let pressed = model.shapes.compactMap { $0.glow?.saturation }
    return pressed.count == model.shapes.count ? pressed.max() ?? 1 : 1
  }
}

/// One shape's glass. Equatable, so a push that changes one shape of a batch
/// leaves the others' bodies alone.
@available(iOS 26.0, *)
struct GlassShapeView: View, Equatable {
  let spec: GlassSpec
  let unions: Namespace.ID

  nonisolated static func == (a: GlassShapeView, b: GlassShapeView) -> Bool {
    a.spec == b.spec && a.unions == b.unions
  }

  var body: some View { shapeView(spec) }

  @ViewBuilder private func shapeView(_ s: GlassSpec) -> some View {
    let base = ZStack(alignment: .topLeading) {
      Color.clear
      ForEach(s.fills) { f in
        fillShape(f)
          .opacity(f.opacity)
          .blendMode(f.blendMode)
          .frame(width: f.frame.width, height: f.frame.height)
          .offset(x: f.frame.minX, y: f.frame.minY)
      }
      ForEach(s.glyphs) { g in
        ZStack(alignment: .topLeading) {
          ForEach(Array(g.layers.enumerated()), id: \.offset) { _, l in
            Image(uiImage: g.image)
              .renderingMode(.template)
              .resizable()
              .foregroundStyle(l.color)
              .opacity(l.opacity)
              .blendMode(l.blend)
          }
        }
        .frame(width: g.frame.width, height: g.frame.height)
        .offset(x: g.frame.minX, y: g.frame.minY)
        // The padded mask may outgrow the shape: a zero-size frame keeps
        // it from growing (and recentring) the stack.
        .frame(width: 0, height: 0, alignment: .topLeading)
        .allowsHitTesting(false)
      }
      if let g = s.glow {
        Color.white.opacity(g.lift)
          .blendMode(.plusLighter)
          .allowsHitTesting(false)
        // Shape-sized, so it never changes the stack's layout.
        Rectangle()
          .fill(g.gradient(in: s.frame.size))
          .blendMode(.plusLighter)
          .allowsHitTesting(false)
        if g.frost > 0 {
          Color(white: g.frostWhite).opacity(g.frost)
            .allowsHitTesting(false)
        }
      }
    }
      .frame(width: s.frame.width, height: s.frame.height)
      // Fills belong to the glass: none reaches past its outline.
      .clipShape(shape(s))
      .glassEffect(glass(s), in: shape(s))
    let united = Group {
      if let u = s.union {
        base.glassEffectUnion(id: u, namespace: unions)
      } else {
        base
      }
    }
    // Only batched glass under a Flutter fade carries an opacity; other
    // shapes take no modifier at all.
    Group {
      if s.opacity < 1 {
        united.opacity(s.opacity)
      } else {
        united
      }
    }
    .position(x: s.frame.midX, y: s.frame.midY)
  }

  @ViewBuilder private func fillShape(_ f: GlassFill) -> some View {
    if f.style == 6 {
      Capsule().strokeBorder(Color.white, lineWidth: 0.67)
    } else {
      Capsule().fill(f.shapeStyle)
    }
  }

  private func glass(_ s: GlassSpec) -> Glass {
    var g: Glass = s.clear ? .clear : .regular
    if let t = s.tint { g = g.tint(Color(uiColor: UIColor(argb: t))) }
    if s.interactive { g = g.interactive() }
    return g
  }

  private func shape(_ s: GlassSpec) -> AnyShape {
    s.capsule
      ? AnyShape(Capsule())
      : AnyShape(RoundedRectangle(cornerRadius: s.radius, style: .continuous))
  }
}

/// Hosts [GlassHostView] in a plain view: clear, not interactive, no safe
/// area and no intrinsic sizing, so frames are exactly the pushed points.
@available(iOS 26.0, *)
final class SwiftUIGlass {
  private let model = GlassModel()
  /// Glyph masks by key (`GlassContentGlyphs`): Dart sends each once.
  private var masks: [Int: UIImage] = [:]
  private var host: UIHostingController<GlassHostView>
  private weak var root: GlassRootView?
  /// False until the creation payload has been applied.
  private var configured = false
  #if DEBUG
  /// Payloads received, and changes SwiftUI was told of (for `debugState`):
  /// a payload that changes nothing must not add to the second.
  private var pushes = 0
  private var publishes = 0
  private var publishWatch: AnyCancellable?
  #endif

  init(root: GlassRootView) {
    self.root = root
    host = Self.makeHost(model, in: root)
    #if DEBUG
    publishWatch = model.objectWillChange.sink { [weak self] in self?.publishes += 1 }
    #endif
  }

  private static func makeHost(
    _ model: GlassModel, in root: UIView
  ) -> UIHostingController<GlassHostView> {
    let host = UIHostingController(rootView: GlassHostView(model: model))
    host.overrideUserInterfaceStyle = model.dark ? .dark : .light
    host.sizingOptions = []
    host.safeAreaRegions = []
    host.view.backgroundColor = .clear
    host.view.isUserInteractionEnabled = false
    host.view.frame = root.bounds
    host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    root.addSubview(host.view)
    return host
  }

  func apply(_ args: [String: Any]) {
    #if DEBUG
    pushes += 1
    #endif
    let m = args["masks"] as? [Any] ?? []
    let scale = root?.window?.screen.scale ?? UIScreen.main.scale
    for k in stride(from: 0, to: m.count - 3, by: 4) {
      guard let key = m[k] as? Int, let w = m[k + 1] as? Int,
        let h = m[k + 2] as? Int, let d = m[k + 3] as? FlutterStandardTypedData,
        let image = GlassGlyph.mask(d.data, width: w, height: h, scale: scale)
      else { continue }
      masks[key] = image
    }
    let shapes = (args["shapes"] as? [[String: Any]] ?? []).enumerated().map {
      GlassSpec(fallbackId: $0.offset, $0.element, masks: masks)
    }
    // Dart drops a mask once nothing draws it.
    let used = Set(shapes.flatMap { $0.glyphs.map(\.key) })
    masks = masks.filter { used.contains($0.key) }
    let spacing = args["spacing"] as? Double ?? 0
    let dark = args["dark"] as? Bool ?? false
    let rethemed = configured && model.dark != dark
    configured = true
    // UIKit traits under the host follow the app's brightness too, not the
    // system's (the SwiftUI colour scheme alone leaves them on the system).
    // Only on a change: pushes come every frame of an animation.
    if model.dark != dark { host.overrideUserInterfaceStyle = dark ? .dark : .light }
    // Flutter animates; SwiftUI must not add its own transitions on top.
    var t = Transaction(animation: nil)
    t.disablesAnimations = true
    withTransaction(t) {
      if model.spacing != spacing { model.spacing = spacing }
      if model.dark != dark { model.dark = dark }
      if model.shapes != shapes { model.shapes = shapes }
      if rethemed {
        // Glass already drawn keeps its old look: hide it, replace its
        // hosting controller below, and draw once the re-themed Flutter
        // content beneath has been on screen for the settle frames.
        model.generation += 1
        model.visible = false
      }
    }
    if rethemed, let root {
      // Replacing only the SwiftUI container leaves UIKit's material
      // compositor state alive. Recreate its hosting controller too, with
      // the final appearance already present before the view is attached.
      if host.parent != nil {
        host.willMove(toParent: nil)
        host.removeFromParent()
      }
      host.view.removeFromSuperview()
      host = Self.makeHost(model, in: root)
      windowChanged()
      root.rearm()
    }
  }

  /// Flutter can release the platform view while it is still in a window;
  /// never leave the hosting controller behind in the Flutter view
  /// controller then.
  deinit {
    if host.parent != nil {
      host.willMove(toParent: nil)
      host.removeFromParent()
    }
  }

  /// Contains the hosting controller in the view controller that shows the
  /// platform view (found through the responder chain), so SwiftUI gets
  /// appearance and trait updates; released again when the view leaves.
  func windowChanged() {
    guard let root else { return }
    if root.window != nil {
      guard host.parent == nil, let parent = root.owningViewController else { return }
      parent.addChild(host)
      host.didMove(toParent: parent)
    } else if host.parent != nil {
      host.willMove(toParent: nil)
      host.removeFromParent()
    }
  }

  /// Starts drawing the glass (see `GlassRootView.onSettled`).
  func show() {
    var t = Transaction(animation: nil)
    t.disablesAnimations = true
    withTransaction(t) { model.visible = true }
  }

  func debugState() -> [String: Any] {
    let v = host.view!
    let insets = v.safeAreaInsets
    var state: [String: Any] = [
      "hosted": v.superview != nil,
      "hostFrame": [v.frame.minX, v.frame.minY, v.frame.width, v.frame.height],
      "safeArea": [insets.top, insets.left, insets.bottom, insets.right],
      "clearBackground": v.backgroundColor == .clear,
      "spacing": model.spacing,
      "dark": model.dark,
      "visible": model.visible,
      "generation": model.generation,
      "contained": host.parent != nil,
      "style": host.overrideUserInterfaceStyle == .dark ? "dark" : "light",
      "ids": model.shapes.map { $0.id },
      "shapes": model.shapes.map {
        [$0.frame.minX, $0.frame.minY, $0.frame.width, $0.frame.height]
      },
      "unions": model.shapes.map { $0.union ?? -1 },
    ]
    #if DEBUG
    state["pushes"] = pushes
    state["publishes"] = publishes
    #endif
    return state
  }
}

/// The platform view's root. Reports once it has been in a window for a
/// few display frames, and again after each `rearm`: glass that first draws
/// before Flutter's content beneath it is on screen can settle on the wrong
/// (light) look for good, even under a dark colour scheme, so the glass
/// waits for that.
final class GlassRootView: UIView {
  /// Display frames to wait after entering a window.
  static let settleFrames = 3

  /// Called each time the wait completes (first draw, and after `rearm`).
  var onSettled: (() -> Void)?
  var onWindowChange: (() -> Void)?
  private var link: CADisplayLink?
  private var frames = 0
  private var armed = true
  /// How many times the wait has completed (for `debugState`).
  private(set) var settledCount = 0

  override func didMoveToWindow() {
    super.didMoveToWindow()
    onWindowChange?()
    if window == nil {
      // Frames off screen do not count: the wait starts over on return.
      link?.invalidate()
      link = nil
    }
    start()
  }

  /// Waits the settle frames again (after a brightness change).
  func rearm() {
    armed = true
    link?.invalidate()
    link = nil
    start()
  }

  private func start() {
    guard armed, window != nil, onSettled != nil, link == nil else { return }
    frames = 0
    let l = CADisplayLink(target: self, selector: #selector(tick))
    l.add(to: .main, forMode: .common)
    link = l
  }

  @objc private func tick() {
    frames += 1
    guard frames >= Self.settleFrames else { return }
    link?.invalidate()
    link = nil
    armed = false
    settledCount += 1
    onSettled?()
  }

  deinit { link?.invalidate() }
}

private extension UIView {
  /// The nearest view controller up the responder chain.
  var owningViewController: UIViewController? {
    var r: UIResponder? = next
    while let current = r {
      if let vc = current as? UIViewController { return vc }
      r = current.next
    }
    return nil
  }
}

private extension UIColor {
  convenience init(argb: Int) {
    self.init(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat((argb >> 24) & 0xFF) / 255)
  }
}
