import 'package:flutter_web_plugins/flutter_web_plugins.dart';

/// The web implementation.
///
/// The web renders the Material 3 path in Dart and needs no plugin
/// channel: `pickGlassPhotos` and the system symbol images are iOS and
/// Android only, and the colour picker keeps its saved palette in the
/// page's `localStorage`. Declaring the platform lets apps depend on the
/// package there. Not exported.
abstract final class AdaptiveLiquidGlassWeb {
  /// Called by the generated plugin registrant; nothing to register.
  static void registerWith(Registrar registrar) {}
}
