import '../shader/shader_program_loader.dart';

/// Loads `progressive_blur.frag` once and shares it. While [program] is `null`
/// (loading, or a failed load) the scroll
/// edge keeps its uniform blur.
class ProgressiveBlurProgram extends ShaderProgramLoader {
  ProgressiveBlurProgram._() : super(assetKey);

  /// The shared instance.
  static final ProgressiveBlurProgram instance = ProgressiveBlurProgram._();

  /// Asset key of the shader inside this package.
  static const String assetKey =
      'packages/adaptive_liquid_glass/shaders/progressive_blur.frag';
}
