import Flutter
import UIKit

/// Hosts the system `UIPasteControl` for `GlassPasteButton`. A paste the
/// user starts from this control is trusted by iOS, so reading the
/// clipboard shows no "Allow Paste" prompt. iOS draws the control only on
/// an opaque background, so it is a filled capsule, not glass.
final class GlassPasteControlFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger; super.init() }
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    GlassPasteControlView(frame: frame, id: viewId, arguments: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

private final class GlassPasteControlView: NSObject, FlutterPlatformView {
  private let root: UIView
  private let channel: FlutterMethodChannel

  init(frame: CGRect, id: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "adaptive_liquid_glass/paste_control_\(id)", binaryMessenger: messenger)
    if #available(iOS 16.0, *) {
      let paste = PasteRoot(frame: frame)
      root = paste
      super.init()
      paste.onPaste = { [weak self] text in self?.channel.invokeMethod("paste", arguments: text) }
      paste.configure(arguments)
      channel.setMethodCallHandler { [weak paste] call, result in
        guard call.method == "update" else { result(FlutterMethodNotImplemented); return }
        paste?.configure(call.arguments as? [String: Any] ?? [:])
        result(nil)
      }
    } else {
      root = UIView(frame: frame)
      super.init()
    }
  }

  func view() -> UIView { root }
  deinit { channel.setMethodCallHandler(nil) }
}

@available(iOS 16.0, *)
private final class PasteRoot: UIView {
  var onPaste: ((String) -> Void)?
  private var control: UIPasteControl?
  private var key: [String: AnyHashable] = [:]

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clear
    pasteConfiguration = UIPasteConfiguration(forAccepting: NSString.self)
  }
  required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

  /// Rebuilds the control when its look changes; UIPasteControl reads its
  /// configuration only at creation.
  func configure(_ args: [String: Any]) {
    let iconOnly = args["iconOnly"] as? Bool ?? false
    let tint = (args["tint"] as? NSNumber)?.uint32Value
    let enabled = args["enabled"] as? Bool ?? true
    let next: [String: AnyHashable] = ["iconOnly": iconOnly, "tint": tint.map { Int($0) } ?? -1]
    if next != key || control == nil {
      key = next
      control?.removeFromSuperview()
      let config = UIPasteControl.Configuration()
      config.displayMode = iconOnly ? .iconOnly : .iconAndLabel
      config.cornerStyle = .capsule
      // Unset colours are the system's: a tinted capsule with white content.
      if let tint {
        config.baseBackgroundColor = UIColor(
          red: CGFloat((tint >> 16) & 0xFF) / 255,
          green: CGFloat((tint >> 8) & 0xFF) / 255,
          blue: CGFloat(tint & 0xFF) / 255,
          alpha: 1)
        config.baseForegroundColor = .white
      }
      let made = UIPasteControl(configuration: config)
      made.target = self
      made.frame = bounds
      made.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      addSubview(made)
      control = made
    }
    control?.isEnabled = enabled
  }

  override func paste(itemProviders: [NSItemProvider]) {
    guard let provider = itemProviders.first(where: { $0.canLoadObject(ofClass: NSString.self) }) else { return }
    _ = provider.loadObject(ofClass: NSString.self) { [weak self] value, _ in
      guard let text = value as? String, !text.isEmpty else { return }
      DispatchQueue.main.async { self?.onPaste?(text) }
    }
  }
}
