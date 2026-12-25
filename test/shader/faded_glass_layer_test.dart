import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/src/shader/faded_glass_layer.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the layers add to the scene.
class _Scene implements ui.SceneBuilder {
  final List<String> calls = [];

  @override
  ui.OffsetEngineLayer pushOffset(
    double dx,
    double dy, {
    ui.OffsetEngineLayer? oldLayer,
  }) {
    calls.add('offset');
    return _Engine();
  }

  @override
  ui.OpacityEngineLayer pushOpacity(
    int alpha, {
    Offset? offset = Offset.zero,
    ui.OpacityEngineLayer? oldLayer,
  }) {
    calls.add('opacity $alpha');
    return _Engine();
  }

  @override
  ui.ClipRectEngineLayer pushClipRect(
    Rect rect, {
    Clip clipBehavior = Clip.antiAlias,
    ui.ClipRectEngineLayer? oldLayer,
  }) {
    calls.add('clip ${rect.width.round()}');
    return _Engine();
  }

  @override
  ui.BackdropFilterEngineLayer pushBackdropFilter(
    ui.ImageFilter filter, {
    BlendMode blendMode = BlendMode.srcOver,
    ui.BackdropFilterEngineLayer? oldLayer,
    int? backdropId,
  }) {
    calls.add(blendMode == BlendMode.srcOver ? 'backdrop' : 'blend');
    return _Engine();
  }

  @override
  void addPicture(
    Offset offset,
    ui.Picture picture, {
    bool isComplexHint = false,
    bool willChangeHint = false,
  }) => calls.add('picture ${names[picture]}');

  @override
  void pop() => calls.add('pop');

  final Map<ui.Picture, String> names = {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Engine
    implements
        ui.OffsetEngineLayer,
        ui.OpacityEngineLayer,
        ui.ClipRectEngineLayer,
        ui.BackdropFilterEngineLayer {
  @override
  void dispose() {}
}

void main() {
  final filter = ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2);

  ui.Picture picture() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 1, 1), Paint());
    return recorder.endRecording();
  }

  const normal = [
    'clip 40',
    'backdrop',
    'pop',
    'pop',
    'offset',
    'picture content',
    'pop',
  ];
  const alone = [
    'clip 60',
    'backdrop',
    'offset',
    'picture content',
    'pop',
    'pop',
    'pop',
  ];
  const flat = ['picture flat', 'offset', 'picture content', 'pop'];

  /// What the glass adds under one or two fades; [wrap] puts layers between
  /// it and the inner one, [beside] something in the fade with it, [blend]
  /// a second pass over the glass.
  List<String> glassIn({
    required int alpha,
    int? outer,
    int fades = 1,
    bool beside = false,
    bool blend = false,
    ContainerLayer? wrap,
  }) {
    final scene = _Scene();
    final flatPicture = picture();
    final content = picture();
    scene.names[flatPicture] = 'flat';
    scene.names[content] = 'content';
    final glass = FadedGlassLayer()
      ..fades = fades
      ..filter = filter
      ..bounds = const Rect.fromLTWH(0, 0, 60, 60)
      ..flat = flatPicture
      ..append(
        ClipRectLayer(clipRect: const Rect.fromLTWH(0, 0, 40, 40))
          ..append(BackdropFilterLayer(filter: filter)),
      );
    if (blend) {
      glass
        ..glassLayers = 2
        ..append(
          ClipRectLayer(clipRect: const Rect.fromLTWH(0, 0, 40, 40))..append(
            BackdropFilterLayer(filter: filter, blendMode: BlendMode.darken),
          ),
        );
    }
    glass.append(
      OffsetLayer()..append(PictureLayer(Rect.zero)..picture = content),
    );
    Layer inner = glass;
    if (wrap != null) inner = wrap..append(glass);
    final fade = OpacityLayer(alpha: alpha)
      ..append(GlassSceneMarker(() {}))
      ..append(inner);
    if (beside) {
      final other = picture();
      scene.names[other] = 'other';
      fade.append(PictureLayer(Rect.zero)..picture = other);
    }
    final ContainerLayer root = outer == null
        ? fade
        : (OpacityLayer(alpha: outer)..append(fade));
    glass.addToScene(scene);
    root.dispose();
    return scene.calls;
  }

  test('a fade at rest draws the backdrop, then the content', () {
    expect(glassIn(alpha: 255), normal);
    expect(glassIn(alpha: 255, beside: true), normal);
  });

  test('alone in a fade: one layer, the content in the backdrop', () {
    expect(glassIn(alpha: 100), alone);
    expect(
      glassIn(
        alpha: 100,
        wrap: ClipRectLayer(clipRect: const Rect.fromLTWH(0, 0, 9, 9)),
      ),
      alone,
    );
  });

  test('sharing a fade: no backdrop', () {
    expect(glassIn(alpha: 100, beside: true), flat);
  });

  test('a layer that draws into a texture of its own is shared too', () {
    expect(
      glassIn(
        alpha: 100,
        wrap: ClipRectLayer(
          clipRect: const Rect.fromLTWH(0, 0, 9, 9),
          clipBehavior: Clip.antiAliasWithSaveLayer,
        ),
      ),
      flat,
    );
  });

  test('a second pass over the glass is drawn at rest only', () {
    expect(glassIn(alpha: 255, blend: true), [
      ...normal.take(4),
      'clip 40',
      'blend',
      'pop',
      'pop',
      ...normal.skip(4),
    ]);
    expect(glassIn(alpha: 100, blend: true), alone);
    expect(glassIn(alpha: 100, blend: true, beside: true), flat);
  });

  test('every counted fade matters, a fade around the page does not', () {
    expect(glassIn(alpha: 255, outer: 100, fades: 2), alone);
    expect(glassIn(alpha: 255, outer: 100, fades: 2, beside: true), flat);
    expect(glassIn(alpha: 255, outer: 100), normal);
    expect(glassIn(alpha: 100, outer: 100), alone);
  });
}
