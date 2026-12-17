/// The Dart half of the macOS, Windows and Linux implementations.
///
/// The desktop platforms render the Material 3 path in Dart and need no
/// native code: `pickGlassPhotos` and the system symbol images are iOS
/// and Android only, and the colour picker keeps its saved palette in a
/// JSON file. Declaring these platforms lets apps depend on the package
/// there. Not exported.
abstract final class AdaptiveLiquidGlassDesktop {
  /// Called by the generated plugin registrant; nothing to register.
  static void registerWith() {}
}
