import 'package:flutter/widgets.dart';

import '../core/glass_constants.dart';
import '../core/glass_variant_constants.dart';

/// Regular glass in SwiftUI's navigation bar, light, fitted on iOS 26.4 to a
/// stock bar over `photo.png` and over flat greys and colours. As the page
/// under it gets lighter the whole item does (`ambientLift`) while the page's
/// own detail is flattened and its colour kept.
const _light = <String, Object?>{
  'saturation': 2.7409,
  'toneLumaMix': 0.3795,
  'fillOpacity': 0.7263,
  'ambientLift': 0.2135,
  'toneKnots': [
    -0.2,
    -0.1822,
    -0.1656,
    -0.147,
    -0.0319,
    0.1963,
    0.3481,
    0.5346,
    0.8109,
  ],
  'smallToneKnots': [
    0.0,
    0.1,
    0.2,
    0.3,
    0.4051,
    0.5852,
    0.8104,
    0.8994,
    0.9915,
  ],
  'fillColor': '#FEFEFE',
  'toneLift': 0.0,
  'dim': 0.0,
};

/// [_light] in dark mode: #131313 over black, #595959 over mid grey.
const _dark = <String, Object?>{
  'saturation': 2.5679,
  'toneLumaMix': 0.9709,
  'fillOpacity': 0.799,
  'ambientLift': 0.7099,
  'toneKnots': [
    0.0055,
    0.1788,
    0.3419,
    0.6405,
    0.8941,
    1.2126,
    1.5,
    1.5,
    1.4998,
  ],
  'fillColor': '#171717',
  'toneLift': 0.0,
  'dim': 0.0,
  'smallToneKnots': GlassVariantConstants.identityToneKnots,
};

/// The glass groups below draw the navigation bar's material.
///
/// Not a `LiquidGlassTheme`: sheets, dialogs and toasts capture that one
/// from the context that presents them, and the material is wrong for their
/// larger glass. Menus, which stay in the tree, reset it with
/// [NavBarGlassScope.none].
class NavBarGlassScope extends InheritedWidget {
  /// Creates the scope.
  const NavBarGlassScope({super.key, required super.child}) : _active = true;

  /// Ends an outer scope.
  const NavBarGlassScope.none({super.key, required super.child})
    : _active = false;

  final bool _active;

  static final _regular = GlassVariantConstants.fromJson(
    _light,
    GlassConstants.standard.regular,
  );
  static final _regularDark = GlassVariantConstants.fromJson(
    _dark,
    GlassConstants.standard.regularDark,
  );

  /// [constants] as glass under [context] draws them: an app's own regular
  /// glass is kept, the standard one becomes the bar's inside a bar.
  static GlassConstants resolve(
    BuildContext context,
    GlassConstants constants,
  ) {
    final active =
        context
            .dependOnInheritedWidgetOfExactType<NavBarGlassScope>()
            ?._active ??
        false;
    if (!active) return constants;
    const standard = GlassConstants.standard;
    return constants.copyWith(
      regular: constants.regular == standard.regular ? _regular : null,
      regularDark: constants.regularDark == standard.regularDark
          ? _regularDark
          : null,
    );
  }

  @override
  bool updateShouldNotify(NavBarGlassScope old) => old._active != _active;
}
