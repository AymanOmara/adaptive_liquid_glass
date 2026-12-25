import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/glass_colors.dart';
import '../core/glass_variant_constants.dart';
import '../core/swiftui_spring.dart';
import '../platform/glass_platform.dart';

/// The drawn tab bar's iOS 27 look, fitted to SwiftUI's `TabView` on iOS
/// 27.0 over white, black, grey ramps, stripes, noise and photos. iOS 26's bar (and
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
    // One 14 pt blur, the same along and across the bar and at any bar
    // size, with a faint sharp copy of the page on top (pageShare).
    'blurSigma': 14.0,
    'blurSizeRef': 0.0,
    'blurAspectPower': 0.0,
    'frostWideMixEdge': 0.0,
    'frostWideMixCentre': 0.0,
    'ambientLift': 0.0,
    'ambientMix': 0.0,
    'fillSizeDrop': 0.0,
    'rimWidth': 1.333,
    'rimBack': 1.0,
    'rimMix': 0.0511,
    'rimMixWidth': 5.3,
    'rimMixCut': 30.0,
    // Bends the page a little, at the edge only.
    'lensStrength': -1.4,
    'lensDecay': 5.0,
    'lensEdge': 0.0,
    'edgeSoftness': 0.5,
    'capsuleEase': 1.0,
  };

  /// On top of the iOS 26 bar's light glass.
  static const lightGlass = <String, Object?>{
    ..._glass,
    'fillColor': '#FFFFFF',
    'fillOpacity': 0.4,
    'pageShare': 0.13,
    'saturation': 1.55,
    'toneLumaMix': 0.944,
    'rimIntensity': 0.147,
    'toneKnots': [
      0.3217,
      0.4189,
      0.5043,
      0.6054,
      0.6896,
      0.7551,
      0.8333,
      0.9079,
      1.0,
    ],
  };

  /// On top of the iOS 26 bar's dark glass.
  static const darkGlass = <String, Object?>{
    ..._glass,
    'fillColor': '#1E1E1E',
    'fillOpacity': 0.3,
    'pageShare': 0.1726,
    'saturation': 1.43,
    'toneLumaMix': 1.0,
    'rimIntensity': 0.2102,
    'toneKnots': [
      0.1655,
      0.3317,
      0.4778,
      0.5902,
      0.6824,
      0.7783,
      0.8452,
      0.8904,
      0.9148,
    ],
  };

  /// What holding the dark bar adds to each of its tone knots: the whole
  /// bar reads 11/255 lighter, whatever the page. The glow under the
  /// finger is on top of that (see BarGlow).
  static const double heldLift = 0.0655;

  /// The bar's shadow, much fainter than iOS 26's. See BarShadow.
  static const double shadowOpacity = 0.015;

  /// See [shadowOpacity].
  static const double shadowSigma = 6;

  /// The dark line hugging the glass from outside: its strength along the
  /// flat edges, and what the round ends add. See BarShadow.
  static const double outline = 0.09;

  /// See [outline].
  static const double outlineEnds = 0.155;

  /// See [outline]: a second line in soft light, which only darkens the
  /// page's mid tones.
  static const double outlineSoft = 0.19;

  /// See [outlineSoft].
  static const double outlineSoftEnds = 0.5;

  /// [outline] in dark mode: at the round ends only.
  static const double outlineDark = 0;

  /// See [outlineDark].
  static const double outlineEndsDark = 0.58;

  /// [outlineSoftEnds] in dark mode.
  static const double outlineSoftEndsDark = 0.33;

  /// How fast the ends' share of the line fades from their tips.
  static const double outlineEndsFalloff = 2.5;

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

  /// The held lens over the pill (`TabBarMetrics.lensGrowX`): 116.6 by 74
  /// pt, still a plain capsule.
  static const double lensGrowX = 22.2;

  /// See [lensGrowX].
  static const double lensGrowY = 19.9;

  /// The lens rising from the pill. It rises once and stays up, wherever it
  /// travels; iOS 26's pops, settles and lifts again on arrival.
  static final SpringDescription press = swiftUISpring(
    response: 0.257,
    dampingFraction: 0.808,
  );

  /// The lens settling into the pill.
  static final SpringDescription release = swiftUISpring(
    response: 0.286,
    dampingFraction: 0.835,
  );

  /// The lens sent to another tab. It runs a little past it and back.
  static final SpringDescription travel = swiftUISpring(
    response: 0.44,
    dampingFraction: 0.74,
  );

  /// The lens stretches along its way and flattens as it speeds up, then
  /// eases back at a steady speed: this much for each pt/s it is faster than
  /// it has lately been ([squashMemory]), up to [squashMax], on [squash].
  static const double squashGain = 0.000276;

  /// The most the lens is asked to stretch, as a share of its width.
  static const double squashMax = 0.136;

  /// How long, in seconds, the lens takes to get used to a speed.
  static const double squashMemory = 0.604;

  /// How much more the lens flattens than it stretches.
  static const double squashFlatten = 2;

  /// The stretch's oscillator; see [squashGain].
  static final SpringDescription squash = swiftUISpring(
    response: 0.521,
    dampingFraction: 0.595,
  );

  static const _lens = <String, Object?>{
    // The band is as wide at the round ends as above and below the bar.
    'lensVertical': 0.0,
    'lensEllipse': 0.0,
    // A thin light line above and below only (lit from [lightAngle]), inside
    // the dark one ([lensOutline]).
    'rimMix': 0.0,
    'rimIntensity': 0.3,
    'rimBack': 1.0,
    'rimWidth': 1.6,
    'dispersion': 0.1,
    'dispersionTangent': -1.0,
    'dim': 0.0,
  };

  /// On top of iOS 26's lens (`tabLensLight`).
  static const lensLight = _lens;

  /// On top of iOS 26's dark lens (`tabLensDark`).
  static const lensDark = <String, Object?>{
    ..._lens,
    'toneKnots': GlassVariantConstants.identityToneKnots,
  };

  /// The dark line around the held lens. See BarShadow.
  static const double lensOutline = 0.2;

  /// See [lensOutline].
  static const double lensOutlineEnds = 0.1;

  /// [lensOutline] in dark mode, the same all round.
  static const double lensOutlineDark = 0.6;

  /// The light lens's shadow (`TabBarMetrics.lensShadowOpacity`).
  static const double lensShadowOpacity = 0.05;
}
