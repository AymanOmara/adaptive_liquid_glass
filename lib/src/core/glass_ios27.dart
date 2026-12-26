import 'dart:math' as math;

import 'glass_constants.dart';
import 'glass_variant_constants.dart';

/// The look of iOS 27's glass, fitted to SwiftUI's `.glassEffect()` on iOS
/// 27.0 over a photo, text and gradients. [GlassConstants.standard] is iOS
/// 26's, which iOS 26 and Android keep.
///
/// Against iOS 26 the page bends along a longer, softer curve, a thin dark
/// outline runs around every shape, the light sits on the top and bottom
/// edges only, and clear glass shows a second, nearly sharp page.
abstract final class GlassIos27 {
  /// The light behind the rim: straight above.
  static const double lightAngle = math.pi / 2;

  static final _regular = GlassVariantConstants.fromJson(
    _light,
    GlassConstants.standard.regular,
  );
  static final _regularDark = GlassVariantConstants.fromJson(
    _dark,
    GlassConstants.standard.regularDark,
  );
  static final _clearGlass = GlassVariantConstants.fromJson(
    _clear,
    GlassConstants.standard.clear,
  );
  static final _clearGlassDark = GlassVariantConstants.fromJson(
    _clear,
    GlassConstants.standard.clearDark,
  );

  /// [constants] as a device on iOS [iosMajorVersion] draws them: from iOS
  /// 27 the standard glass becomes iOS 27's, an app's own is kept.
  static GlassConstants resolve(
    GlassConstants constants,
    int? iosMajorVersion,
  ) {
    if ((iosMajorVersion ?? 0) < 27) return constants;
    const standard = GlassConstants.standard;
    return constants.copyWith(
      regular: constants.regular == standard.regular ? _regular : null,
      regularDark: constants.regularDark == standard.regularDark
          ? _regularDark
          : null,
      clear: constants.clear == standard.clear ? _clearGlass : null,
      clearDark: constants.clearDark == standard.clearDark
          ? _clearGlassDark
          : null,
    );
  }

  /// [angle], or from iOS 27 [lightAngle] in place of the [standard] one.
  static double resolveLight(
    double angle,
    double standard,
    int? iosMajorVersion,
  ) => (iosMajorVersion ?? 0) >= 27 && angle == standard ? lightAngle : angle;
}

/// Regular glass, light.
const _light = <String, Object?>{
  'toneKnots': [
    0.204,
    0.335,
    0.4654,
    0.5428,
    0.6178,
    0.7293,
    0.8002,
    0.9109,
    1.0,
  ],
  'smallSizeLo': 0.0,
  'smallSizeHi': 0.0,
  'smallMaterial': null,
  'ambientMix': 0.0,
  'rimMixWidth': 8.5903,
  'rimMixCut': 30.0,
  'rimBack': 1.0,
  'toneLumaMix': 0.9274,
  'pageBlendSizeLo': 40.0,
  'pageBlendSizeHi': 60.0,
  'pageBlendSigma': 0.1509,
  'quadLensAmount': 0.0,
  'quadLensAmountPerHalf': 1.0,
  'quadLensAmountMax': 60.0,
  'quadLensRound': 1.0,
  'quadLensBand': 0.0,
  'quadLensBandPerHalf': 0.5,
  'quadLensShare': 0.0778,
  'pageShare': 0.0053,
  'pageBlend': 0.3613,
  'pageBlendSaturation': 1.6083,
  'edgeSoftness': 0.5,
  'capsuleEase': 1.0,
  'outline': 0.1662,
  'outlineSide': 0.2921,
  'tintDeepen': 0.445,
  'tintOutline': 1.045,
  'blurSigma': 6.8104,
  'blurSizeRef': 0.0,
  'frostWideSigma': 17.3652,
  'frostWideMixEdge': 0.793,
  'frostWideMixCentre': 0.4638,
  'frostWideSizeRef': 70.0,
  'frostWideSizeDrop': 0.0796,
  'lensSizeRef': 0.0,
  'dispersion': 0.0,
  'rimWidth': 1.7,
  'rimIntensity': 0.0764,
  'fillColor': '#FFFFFF',
  'fillOpacity': 0.4,
  'saturation': 1.6009,
  'dim': 0.0,
  'shadowOpacity': 0.0,
  'tintStrength': 1.0,
};

/// Regular glass, dark.
const _dark = <String, Object?>{
  'toneKnots': [
    0.129,
    0.2661,
    0.409,
    0.517,
    0.5969,
    0.6451,
    0.6582,
    0.66,
    0.6275,
  ],
  'smallSizeLo': 40.0,
  'smallSizeHi': 60.0,
  'smallMaterial': {
    'saturation': 1.4432,
    'toneKnots': [
      0.205,
      0.37,
      0.4877,
      0.6155,
      0.711,
      0.7984,
      0.8269,
      0.9291,
      0.9846,
    ],
    'toneLumaMix': 1.0,
    'fillColor': '#1E1E1E',
    'fillOpacity': 0.3,
    'ambientLift': 0.0,
  },
  'rimMixWidth': 12.0,
  'rimMixCut': 30.0,
  'toneLift': 0.0,
  'blurAspectPower': 0.0,
  'rimBack': 1.0,
  'toneLumaMix': 0.9633,
  'pageBlendSigma': 0.5703,
  'quadLensAmount': 0.0,
  'quadLensAmountPerHalf': 1.0,
  'quadLensAmountMax': 60.0,
  'quadLensRound': 1.0,
  'quadLensBand': 0.0,
  'quadLensBandPerHalf': 0.5,
  'quadLensShare': 0.0471,
  'pageShare': 0.0077,
  'pageBlend': -0.3115,
  'pageBlendSaturation': 1.4609,
  'edgeSoftness': 0.5,
  'capsuleEase': 1.0,
  'outline': 0.03,
  'outlineSide': 0.6,
  'tintLighten': 0.12,
  'blurSigma': 10.4016,
  'blurSizeRef': 0.0,
  'frostWideSigma': 25.9291,
  'frostWideMixEdge': 0.4801,
  'frostWideMixCentre': 0.3679,
  'frostWideSizeRef': 70.0,
  'frostWideSizeDrop': 0.0138,
  'lensSizeRef': 0.0,
  'rimWidth': 1.4756,
  'rimIntensity': 0.1428,
  'fillColor': '#1E1E1E',
  'fillOpacity': 0.3,
  'saturation': 1.4631,
  'dim': 0.0,
  'shadowRadius': 18.3243,
  'shadowOpacity': 0.0643,
  'tintStrength': 1.0,
  'pageBlendSizeLo': 40.0,
  'pageBlendSizeHi': 60.0,
};

/// Clear glass, the same in light and dark.
const _clear = <String, Object?>{
  'toneKnots': [
    0.1255,
    0.245,
    0.364,
    0.484,
    0.603,
    0.722,
    0.842,
    0.961,
    1.0805,
  ],
  'smallToneKnots': GlassVariantConstants.identityToneKnots,
  'smallMaterial': null,
  'postBlurShare': 0.3905,
  'normalRadiusScale': 1.5234,
  'lensEdge': 0.0,
  'rimMix': 0.044,
  'rimMixWidth': 1.1944,
  'rimBack': 1.0,
  'toneLumaMix': 0.5,
  'quadLensAmount': 0.0,
  'quadLensAmountPerHalf': 1.3,
  'quadLensBand': 20.0,
  'quadLensBandPerHalf': 0.0,
  'edgeSoftness': 0.5,
  'capsuleEase': 1.0,
  'pageMix': 0.2552,
  'outlineSide': 0.32,
  'blurSigma': 1.6301,
  'frostWideSigma': 0.0,
  'frostWideMixEdge': 0.0,
  'frostWideMixCentre': 0.0,
  'lensSizeRef': 0.0,
  'rimWidth': 1.5787,
  'rimIntensity': 0.3899,
  'fillOpacity': 0.0,
  'saturation': 1.109,
  'dim': 0.0,
  'shadowOpacity': 0.0,
  'quadLensAmountMax': 60.0,
  'quadLensRound': 1.0,
  'pageBlendSigma': 0.4555,
  'pageBlendSaturation': 1.0,
  'lensEdgeDecay': 0.6,
  'rimMixCut': 1.0,
  'rimMixLumaFloor': 1.0,
  'fillColor': '#FEFCFC',
  'shadowRadius': 29.31,
};
