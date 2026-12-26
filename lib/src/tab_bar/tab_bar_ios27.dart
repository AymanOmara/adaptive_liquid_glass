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
    // size, with a faint, nearly sharp copy of the page on top (pageBlend,
    // pageMix): bent like the glass, so text folds at the edge as Apple's.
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
    'pageShare': 0.0,
    'pageMix': 0.09,
    'pageBlend': 0.371,
    'pageBlendSigma': 0.6,
    'pageBlendSaturation': 2.081,
    'saturation': 1.4,
    'toneLumaMix': 0.944,
    'rimIntensity': 0.147,
    'toneKnots': [
      0.1944,
      0.3042,
      0.4078,
      0.5177,
      0.6131,
      0.7068,
      0.8003,
      0.905,
      0.992,
    ],
  };

  /// On top of the iOS 26 bar's dark glass.
  static const darkGlass = <String, Object?>{
    ..._glass,
    'fillColor': '#1E1E1E',
    'fillOpacity': 0.3,
    'pageShare': 0.0,
    'pageBlend': -0.28,
    'pageBlendSigma': 0.5,
    'pageBlendSaturation': 1.272,
    'saturation': 1.5,
    'toneLumaMix': 1.0,
    'rimIntensity': 0.31,
    'toneKnots': [
      0.19,
      0.33,
      0.501,
      0.626,
      0.7096,
      0.7945,
      0.8754,
      0.944,
      0.9997,
    ],
  };

  /// What holding the bar adds to each of its tone knots: the whole bar
  /// reads 11/255 lighter, whatever the page. The glow under the finger is
  /// on top of that (see BarGlow).
  static const double heldLift = 0.0685;

  /// See [heldLift].
  static const double heldLiftDark = 0.086;

  /// Peak white of the dark bar's glow under the finger, a little stronger
  /// than iOS 26's (TabBarMetrics.glow).
  static const double darkGlow = 0.115;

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

  /// The selected pill over glass x of lightness l:
  /// scale·x + [pillLightness]·l + lift. It darkens the glass in dark mode
  /// too, where iOS 26's lightens it, and keeps its colour.
  static const double pillScale = 1.194;

  /// See [pillScale].
  static const double pillLightness = -0.071;

  /// See [pillScale].
  static const double pillLift = -0.192;

  /// [pillScale] in dark mode.
  static const double pillScaleDark = 1.208;

  /// [pillLightness] in dark mode.
  static const double pillLightnessDark = -0.338;

  /// See [pillScaleDark].
  static const double pillLiftDark = -0.0686;

  /// The dark pill's opacity on native glass, where it darkens
  /// (`TabBarMetrics.nativePillStyle`): 22 levels on a black page, up to 31
  /// over greys. In light mode iOS 26's 0.072 still matches a white page.
  static const double nativePillOpacityDark = 0.09;

  /// The held lens over the pill (`TabBarMetrics.lensGrowX`): 115.8 by
  /// 72.3 pt, still a plain capsule.
  static const double lensGrowX = 21.4;

  /// See [lensGrowX].
  static const double lensGrowY = 18.2;

  /// How far the lens leads the finger away from the bar's middle
  /// (`TabBarMetrics.lensGain`).
  static const double lensGain = 1.037;

  /// How long the pill takes to fade inside the rising lens, evenly.
  static const Duration pillLeave = Duration(milliseconds: 128);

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

  /// How long a quick tap's lens stays up before it settles, still
  /// travelling: counted from its first frame, so ~141 ms from the touch.
  static const Duration tapHold = Duration(milliseconds: 130);

  /// How far a quick tap's lens lifts once the finger is gone.
  static const double tapLift = 0.64;

  /// [release] after a quick tap: slower, and a little past the pill.
  static final SpringDescription tapSettle = swiftUISpring(
    response: 0.628,
    dampingFraction: 0.413,
  );

  /// [travel] once a quick tap's lens settles: it coasts to its tab.
  static final SpringDescription tapTravel = swiftUISpring(
    response: 0.747,
    dampingFraction: 1.04,
  );

  /// The lens stretches along its way and flattens as it speeds up, then
  /// eases back at a steady speed: this much for each pt/s it is faster than
  /// it has lately been ([squashMemory]), up to [squashMax], on [squash].
  static const double squashGain = 0.00117;

  /// The most the lens is asked to stretch, as a share of its width.
  static const double squashMax = 0.268;

  /// How long, in seconds, the lens takes to get used to a speed.
  static const double squashMemory = 0.054;

  /// [squashMemory] while the lens is slower than it has lately been.
  static const double squashMemorySlowing = 0.034;

  /// How much more the lens flattens than it stretches.
  static const double squashFlatten = 1.665;

  /// The stretch's oscillator; see [squashGain].
  static final SpringDescription squash = swiftUISpring(
    response: 0.863,
    dampingFraction: 0.411,
  );

  static const _lens = <String, Object?>{
    // One smooth bend all round: the picture (bar, its edge and the page) seen
    // from about 4 pt further out, easing off 21 pt in; in the outer 1.5 pt it
    // turns inward, so the bar's edge shows again along the outline.
    'lensVertical': 0.0,
    'lensEllipse': 0.0,
    'lensBand': 21.1,
    'lensStrength': 0.3,
    'lensEdge': 12.7,
    'lensEdgeDecay': 2.02,
    'lensSpectrum': 3.03,
    // The bar's own outline.
    'capsuleEase': 1.0,
    // Its only line is the dark one ([lensOutline]).
    'rimMix': 0.0,
    'rimIntensity': 0.0,
    'dispersion': 0.0,
    'dispersionTangent': 0.0,
    'dim': 0.0,
  };

  /// How far beyond the bar (logical px) the held lens still shows the page:
  /// all its bend reaches.
  static const double lensReach = 6;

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
  static const double lensShadowOpacity = 0.1;
}
