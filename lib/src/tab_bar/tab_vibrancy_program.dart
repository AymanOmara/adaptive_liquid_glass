import '../shader/shader_program_loader.dart';

/// Loads `tab_vibrancy.frag` once and shares it. While [program] is `null`
/// (loading, or a failed load) the labels
/// keep flat colours.
class TabVibrancyProgram extends ShaderProgramLoader {
  TabVibrancyProgram._() : super(assetKey);

  /// The shared instance.
  static final TabVibrancyProgram instance = TabVibrancyProgram._();

  /// Asset key of the shader inside this package.
  static const String assetKey =
      'packages/adaptive_liquid_glass/shaders/tab_vibrancy.frag';
}
