import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// Loads one of the package's fragment shaders once and shares it.
/// Internal.
abstract class ShaderProgramLoader {
  /// Creates a loader for the shader at [asset].
  ShaderProgramLoader(this.asset);

  /// Asset key of the shader.
  final String asset;

  final ValueNotifier<ui.FragmentProgram?> _program = ValueNotifier(null);
  Future<void>? _loading;
  bool _skipLoad = false;
  int _debugLoadCalls = 0;

  /// The loaded program, or `null` until [load] succeeds.
  ValueListenable<ui.FragmentProgram?> get program => _program;

  /// How many times [load] was called since [debugReset].
  @visibleForTesting
  int get debugLoadCalls => _debugLoadCalls;

  /// Starts loading (idempotent). A failure is reported to [FlutterError],
  /// leaves [program] `null`, and lets a later call retry.
  Future<void> load() {
    _debugLoadCalls++;
    if (_skipLoad) return Future.value();
    return _loading ??= ui.FragmentProgram.fromAsset(asset)
        .then<void>((p) => _program.value = p)
        .catchError((Object e, StackTrace s) {
          _loading = null;
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: e,
              stack: s,
              library: 'adaptive_liquid_glass',
              context: ErrorDescription('loading ${asset.split('/').last}'),
            ),
          );
        });
  }

  /// Sets the program, as if [load] had finished with it.
  @visibleForTesting
  set debugProgram(ui.FragmentProgram? value) => _program.value = value;

  /// Clears the loaded program. With [skipLoad], [load] does nothing.
  @visibleForTesting
  void debugReset({bool skipLoad = false}) {
    _skipLoad = skipLoad;
    _loading = null;
    _program.value = null;
    _debugLoadCalls = 0;
  }
}
