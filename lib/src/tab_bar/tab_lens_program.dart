import '../shader/shader_program_loader.dart';

/// Loads `tab_lens_content.frag` once and shares it. While [program] is `null`
/// (loading, or a failed load) the tab bar
/// refracts its copy with the glass instead.
class TabLensProgram extends ShaderProgramLoader {
  TabLensProgram._() : super(assetKey);

  /// The shared instance.
  static final TabLensProgram instance = TabLensProgram._();

  /// Asset key of the shader inside this package.
  static const String assetKey =
      'packages/adaptive_liquid_glass/shaders/tab_lens_content.frag';
}
