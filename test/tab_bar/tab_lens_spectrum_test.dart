import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:adaptive_liquid_glass/src/tab_bar/tab_lens.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _dpr = 3.0;
const _size = Size(200, 120);
const _lens = Size(97.4, 73.3);

/// The held lens over [page], as rendered; indexed by logical px.
Future<List<int> Function(double x, double y)> _render(
  WidgetTester t,
  Widget page,
) async {
  t.view.devicePixelRatio = _dpr;
  t.view.physicalSize = _size * _dpr;
  addTearDown(t.view.reset);
  GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
    platform: TargetPlatform.iOS,
    iosMajorVersion: 27,
    reduceTransparency: false,
    shaderSupported: true,
  );
  GlassProgram.instance.debugReset(skipLoad: true);
  await t.runAsync(
    () async => GlassProgram.instance.debugProgram =
        await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
  );
  final key = GlobalKey();
  await t.pumpWidget(
    MediaQuery(
      data: MediaQueryData.fromView(t.view)
          .copyWith(platformBrightness: Brightness.dark),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: Stack(
            fit: StackFit.expand,
            children: [
              page,
              Builder(
                builder: (context) => withTabLens(
                  context,
                  Center(
                    child: LiquidGlass(
                      mode: GlassRenderMode.shader,
                      glass: Glass.clear,
                      child: SizedBox.fromSize(size: _lens),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await t.pump();
  late ByteData bytes;
  late int width;
  await t.runAsync(() async {
    final box =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await box.toImage(pixelRatio: _dpr);
    width = image.width;
    bytes = (await image.toByteData())!;
    image.dispose();
  });
  await t.pumpWidget(const SizedBox());
  return (double x, double y) {
    final at = ((y * _dpr).floor() * width + (x * _dpr).floor()) * 4;
    return [for (var c = 0; c < 3; c++) bytes.getUint8(at + c)];
  };
}

// Runs under `flutter test --enable-impeller`; shader filters need it.
void main() {
  tearDown(() {
    GlassPlatform.instance.debugReset();
    GlassProgram.instance.debugReset();
  });

  testWidgets('the held lens splits a white line into evenly spaced colours', (
    t,
  ) async {
    final at = await _render(
      t,
      const ColoredBox(
        color: Color(0xFF000000),
        child: Center(
          child: SizedBox(
            width: 2,
            height: 120,
            child: ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    final mid = _size.width / 2;
    // How far from the line each colour is brightest.
    double brightest(int channel, double y) {
      var best = (-1, 0.0, 0);
      for (var o = -14.0; o <= 14; o += 1 / _dpr) {
        final v = at(mid + o, y)[channel];
        if (v > best.$1) best = (v, o, 1);
        if (v == best.$1 && best.$3 > 0) {
          best = (v, (best.$2 * best.$3 + o) / (best.$3 + 1), best.$3 + 1);
        }
      }
      return best.$2;
    }

    final top = (_size.height - _lens.height) / 2 + 5;
    for (final (y, side) in [(top, 1), (_size.height - top, -1)]) {
      // SwiftUI's TabView: seven copies 3.03 pt apart, blue at one end,
      // green in the middle, red at the other; mirrored below.
      expect(brightest(0, y) * side, closeTo(9.1, 1));
      expect(brightest(1, y), closeTo(0, 0.7));
      expect(brightest(2, y) * side, closeTo(-9.1, 1));
      // The middle copy is a soft green, not a pure one.
      final [r, g, b] = at(mid, y);
      expect(r / g, closeTo(0.5, 0.1));
      expect(b / g, closeTo(0.5, 0.1));
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('the held lens leaves the middle one plain colour', (t) async {
    final at = await _render(
      t,
      const ColoredBox(
        color: Color(0xFF000000),
        child: Center(
          child: SizedBox(
            width: 2,
            height: 120,
            child: ColoredBox(color: Color(0xFFFFFFFF)),
          ),
        ),
      ),
    );
    // SwiftUI's TabView: the colours have joined up 20 pt in.
    final y = (_size.height - _lens.height) / 2 + 24;
    final line = at(_size.width / 2, y);
    expect(line.reduce(math.min), greaterThan(150));
    for (final off in [-9.0, -6.0, -3.0, 3.0, 6.0, 9.0]) {
      final p = at(_size.width / 2 + off, y);
      final page = at(_size.width / 2 + 20, y);
      for (var c = 0; c < 3; c++) {
        expect(p[c], closeTo(page[c], 6), reason: '$off pt off, channel $c');
      }
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('the held lens shows the bar as a rainbow along its outline', (
    t,
  ) async {
    // The bar's bright edge, 5 pt inside a lens that overhangs it.
    final top = (_size.height - _lens.height) / 2;
    Widget line(Color color, double height) =>
        SizedBox(height: height, child: ColoredBox(color: color));
    final at = await _render(
      t,
      ColoredBox(
        color: const Color(0xFF000000),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: top + 5),
            line(const Color(0xFF5A5A5A), 1),
            line(const Color(0xFF232323), _lens.height - 12),
            line(const Color(0xFF5A5A5A), 1),
          ],
        ),
      ),
    );
    // SwiftUI's TabView held over black: the bend turns inward in the outer
    // 1.5 pt, so the bar shows there, blue outside and red inside, with the
    // black page between it and the bar itself.
    for (final (edge, inward) in [(top, 1), (_size.height - top, -1)]) {
      List<int> row(int px) =>
          at(_size.width / 2, edge + inward * (px + 0.5) / _dpr);
      final rim = [for (var i = 0; i < 6; i++) row(i)];
      // Where a colour's light sits, in px from the outline.
      double centre(int channel) {
        var sum = 0.0, at = 0.0;
        for (final (i, p) in rim.indexed) {
          sum += p[channel];
          at += p[channel] * i;
        }
        return at / sum;
      }

      expect(rim.expand((p) => p).reduce(math.max), greaterThan(60));
      expect(centre(2), lessThan(centre(1)), reason: '$rim');
      expect(centre(1), lessThan(centre(0) - 0.2), reason: '$rim');
      expect(rim.any((p) => p[0] > p[2] + 30), isTrue, reason: '$rim');
      expect(row(8).reduce(math.max), lessThan(25), reason: '$rim');
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('the rainbow of the held lens turns round its corners', (t) async {
    // The bar 5 pt inside a lens that overhangs it, over a black page.
    final top = (_size.height - _lens.height) / 2;
    final at = await _render(
      t,
      ColoredBox(
        color: const Color(0xFF000000),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: top + 5),
          child: const ColoredBox(color: Color(0xFF6E6E6E)),
        ),
      ),
    );
    final left = (_size.width - _lens.width) / 2;
    // How far in from the lens's [side] the colour reaches into the black
    // window between the bar and the outline.
    double reach(int channel, int side, double y) {
      final from = side < 0 ? left : _size.width - left;
      for (var o = _lens.width / 2; o > 0; o -= 1 / _dpr) {
        if (at(from - side * o, y)[channel] > 15) return o;
      }
      return 0;
    }

    // SwiftUI's TabView: each colour sees the lens 3 pt further along, so the
    // corners end in red at the top left and the bottom right, in blue at the
    // other two.
    for (final (y, turn) in [(top + 3, 1), (_size.height - top - 3, -1)]) {
      for (final side in [-1, 1]) {
        final red = reach(0, side, y);
        final blue = reach(2, side, y);
        expect(
          (red - blue) * side * turn,
          lessThan(-6),
          reason: '$side $turn: red $red, blue $blue',
        );
      }
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);

  testWidgets('the held lens keeps an even page even up to its outline', (
    t,
  ) async {
    final at = await _render(t, const ColoredBox(color: Color(0xFF606060)));
    final middle = at(_size.width / 2, _size.height / 2);
    for (final x in [1.0, 4.0, 8.0, 16.0]) {
      final p = at((_size.width - _lens.width) / 2 + x, _size.height / 2);
      for (var c = 0; c < 3; c++) {
        expect(p[c], closeTo(middle[c], 3), reason: '$x pt in, channel $c');
      }
    }
  }, skip: !ui.ImageFilter.isShaderFilterSupported);
}
