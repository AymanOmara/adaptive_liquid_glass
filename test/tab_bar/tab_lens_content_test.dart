import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_content.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_vibrancy_program.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _box = Size(300, 80);
const _lens = Rect.fromLTRB(160, 15, 260, 65);

/// Paints [_box] and [overhang] beyond its right, as a label's text does
/// whose font reports larger bounds than its line.
class _Overhanging extends CustomPainter {
  const _Overhanging(this.overhang);

  final double overhang;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Offset.zero & Size(size.width + overhang, size.height),
    Paint()..color = const Color(0xFFFF0000),
  );

  @override
  bool shouldRepaint(_Overhanging old) => old.overhang != overhang;
}

/// Where the red content shows on screen.
Future<Rect> _shown(
  WidgetTester t, {
  required bool vibrant,
  required double overhang,
}) async {
  final key = GlobalKey();
  Widget page() => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: SizedBox(
            width: 400,
            height: 200,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: Offset.zero & _box,
                  child: TabLensContent(
                    box: _box,
                    lens: _lens,
                    vibrant: vibrant,
                    dark: true,
                    fallback: const SizedBox(),
                    child: CustomPaint(painter: _Overhanging(overhang)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpWidget(page());
  await t.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await t.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData())!;
    Rect? r;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (bytes.getUint8((y * image.width + x) * 4) < 100) continue;
        final p = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
        r = r?.expandToInclude(p) ?? p;
      }
    }
    image.dispose();
    return r ?? Rect.zero;
  }))!;
}

void main() {
  // Runs under `flutter test --enable-impeller`; shader filters need it.
  for (final vibrant in const [false, true]) {
    for (final overhang in const [0.0, 20.0]) {
      testWidgets('content overhanging its box by $overhang keeps to the lens '
          '(vibrant: $vibrant)', (t) async {
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        // The engine hands the filter the drawn content, not the box: an
        // overhang stretched the lens to the right of its glass.
        await t.runAsync(() async {
          TabLensProgram.instance.debugProgram = await ui
              .FragmentProgram.fromAsset('shaders/tab_lens_content.frag');
          TabVibrancyProgram.instance.debugProgram =
              await ui.FragmentProgram.fromAsset('shaders/tab_vibrancy.frag');
        });
        final shown = await _shown(t, vibrant: vibrant, overhang: overhang);
        expect(shown.left, closeTo(_lens.left, 1.5));
        expect(shown.right, closeTo(_lens.right, 1.5));
        expect(shown.top, closeTo(_lens.top, 1.5));
        expect(shown.bottom, closeTo(_lens.bottom, 1.5));
      }, skip: !ui.ImageFilter.isShaderFilterSupported);
    }
  }
}
