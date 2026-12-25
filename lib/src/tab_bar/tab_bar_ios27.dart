import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/glass_colors.dart';
import '../platform/glass_platform.dart';

/// The drawn tab bar's iOS 27 look, fitted to SwiftUI's `TabView` on iOS
/// 27.0 over white, black, grey ramps and `photo.png`. iOS 26's bar (and
/// Android's) keeps the values in `TabBarMetrics` and `tab_lens.dart`.
abstract final class TabBarIos27 {
  /// Whether this device's own tab bar has the iOS 27 look.
  static bool get active =>
      (GlassPlatform.instance.environment.value.iosMajorVersion ?? 0) >= 27;

  /// The selected tab's colour for this device's iOS.
  static CupertinoDynamicColor get selected =>
      active ? GlassColors.tabBarSelectedIos27 : GlassColors.tabBarSelected;

  /// The unselected tabs' colour for this device's iOS.
  static CupertinoDynamicColor get label =>
      active ? GlassColors.tabBarLabelIos27 : GlassColors.tabBarLabel;

  /// The light behind the rim: straight above, so the top and bottom edges
  /// are lit alike and the round ends are not.
  static const double lightAngle = math.pi / 2;

  static const _glass = <String, Object?>{
    // Frosted far more than iOS 26's bar, with a faint sharp copy of the
    // page on top.
    'pageShare': 0.12,
    'blurSigma': 9.0,
    'frostWideSigma': 20.0,
    'frostWideSizeDrop': 0.0,
    'toneLumaMix': 0.1,
    'ambientLift': 0.0,
    'ambientMix': 0.0,
    'fillSizeDrop': 0.0,
    'rimWidth': 1.333,
    'rimBack': 1.0,
    'rimMix': 0.0511,
    'rimMixWidth': 5.3,
    'rimMixCut': 30.0,
  };

  /// On top of the iOS 26 bar's light glass.
  static const lightGlass = <String, Object?>{
    ..._glass,
    'fillColor': '#FFFFFF',
    'fillOpacity': 0.4,
    'saturation': 2.6,
    'frostWideMixEdge': 0.7,
    'frostWideMixCentre': 0.7,
    'rimIntensity': 0.125,
    'toneKnots': [
      0.3138,
      0.389,
      0.4788,
      0.5614,
      0.6457,
      0.7259,
      0.8043,
      0.8984,
      1.0,
    ],
  };

  /// On top of the iOS 26 bar's dark glass.
  static const darkGlass = <String, Object?>{
    ..._glass,
    'fillColor': '#1E1E1E',
    'fillOpacity': 0.3,
    'saturation': 2.4,
    'frostWideMixEdge': 0.6,
    'frostWideMixCentre': 0.6,
    'rimIntensity': 0.2102,
    'toneKnots': [
      0.1534,
      0.313,
      0.4599,
      0.5852,
      0.6925,
      0.7764,
      0.8395,
      0.894,
      0.9453,
    ],
  };

  /// What holding the dark bar adds to each of its tone knots: the whole
  /// bar reads 11/255 lighter, whatever the page. The glow under the
  /// finger is on top of that (see BarGlow).
  static const double heldLift = 0.0616;

  /// The bar's shadow, much fainter than iOS 26's. See BarShadow.
  static const double shadowOpacity = 0.015;

  /// See [shadowOpacity].
  static const double shadowSigma = 6;

  /// The dark line hugging the glass from outside: its strength along the
  /// flat edges, and what the round ends add. See BarShadow.
  static const double outline = 0.095;

  /// See [outline].
  static const double outlineEnds = 0.215;

  /// [outline] in dark mode: at the round ends only.
  static const double outlineDark = 0;

  /// See [outlineDark].
  static const double outlineEndsDark = 0.59;

  /// The selected tint moves by one lightness for all its channels: this
  /// share of the glass's change from the reference.
  static const double tintGain = 0.3;

  /// See [tintGain].
  static const double tintReference = 0.92;

  /// [tintGain] in dark mode.
  static const double tintGainDark = 0.58;

  /// See [tintGainDark]. The tint on native glass starts here too: it is
  /// the dark pill's own level over a black page.
  static const double tintReferenceDark = 0.039;

  /// How far that lightness is the glass's brightest channel rather than
  /// its luminance, in dark mode (0 in light). Read from one photo.
  static const double tintPeakDark = 0.8;

  /// The selected pill over glass x: scale·x + lift. It darkens the glass
  /// in dark mode too, where iOS 26's lightens it.
  static const double pillScale = 1.12;

  /// See [pillScale].
  static const double pillLift = -0.2;

  /// [pillScale] in dark mode.
  static const double pillScaleDark = 0.87;

  /// See [pillScaleDark].
  static const double pillLiftDark = -0.0686;

  /// The dark pill's opacity on native glass, where it darkens
  /// (`TabBarMetrics.nativePillStyle`): 22 levels on a black page, up to 31
  /// over greys. In light mode iOS 26's 0.072 still matches a white page.
  static const double nativePillOpacityDark = 0.09;
}
