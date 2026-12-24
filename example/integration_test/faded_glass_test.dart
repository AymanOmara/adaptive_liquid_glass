import 'dart:math';
import 'dart:typed_data';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _page = Color(0xFFE8F1EC);
const _green = Color(0xFF087A5A);

/// Shader glass under an `Opacity` or `FadeTransition` fades like anything
/// else: at opacity a, a pixel is a of the way from the page to the glass
/// (as with iOS 26.4's own glass).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => GlassProgram.instance.load());

  final key = GlobalKey();

  Widget glass({Color? tint}) => SizedBox(
    width: 300,
    height: 50,
    child: LiquidGlass(
      mode: GlassRenderMode.shader,
      shape: const GlassShape.capsule(),
      glass: tint == null ? Glass.regular : Glass.regular.tint(tint),
      // Content matters: with none, Flutter hands the fade to the glass
      // and nothing goes wrong. It stays clear of the measured middle.
      child: const Align(
        alignment: Alignment(-0.8, 0),
        child: Text('Send', style: TextStyle(color: Color(0xFF000000))),
      ),
    ),
  );

  Future<void> show(WidgetTester t, Widget child) async {
    await t.pumpWidget(
      MediaQuery.fromView(
        view: t.view,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: ColoredBox(color: _page, child: child),
          ),
        ),
      ),
    );
    await t.pump();
    await t.pump();
  }

  /// The colour at the middle of the glass whose centre is [y] below the
  /// top, now.
  Future<List<int>> colorAt(WidgetTester t, double y) async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    // At the screen's scale: the shader draws in physical pixels.
    final dpr = t.view.devicePixelRatio;
    final image = await boundary.toImage(pixelRatio: dpr);
    final ByteData data = (await image.toByteData())!;
    final i = ((y * dpr).round() * image.width + image.width ~/ 2) * 4;
    image.dispose();
    return [for (var c = 0; c < 3; c++) data.getUint8(i + c)];
  }

  List<int> mix(List<int> page, List<int> glass, double a) => [
    for (var c = 0; c < 3; c++) (page[c] + (glass[c] - page[c]) * a).round(),
  ];

  void expectNear(List<int> actual, List<int> expected, int slack, String of) {
    // ignore: avoid_print
    print('$of: $actual, want $expected');
    for (var c = 0; c < 3; c++) {
      expect(actual[c], closeTo(expected[c], slack), reason: of);
    }
  }

  List<int> rgb(Color c) => [
    for (final v in [c.r, c.g, c.b]) (v * 255).round(),
  ];

  /// The unfaded glass the others are measured against.
  Future<List<int>> fullAt(WidgetTester t, double y, Color page) async {
    final full = await colorAt(t, y);
    expect(
      [for (var c = 0; c < 3; c++) (full[c] - rgb(page)[c]).abs()].reduce(max),
      greaterThan(5),
      reason: 'no glass drawn: $full',
    );
    return full;
  }

  Widget at(double y, Widget child) => Positioned(
    left: 0,
    right: 0,
    top: y - 25,
    child: Center(child: child),
  );

  for (final (name, tint) in [('tinted', _green), ('plain', null)]) {
    testWidgets('$name glass under its own fade', (t) async {
      await show(
        t,
        Stack(
          children: [
            at(200, glass(tint: tint)),
            at(350, Opacity(opacity: 0.4, child: glass(tint: tint))),
            at(500, Opacity(opacity: 0.9, child: glass(tint: tint))),
          ],
        ),
      );
      final full = await fullAt(t, 200, _page);
      for (final (y, a) in [(350.0, 0.4), (500.0, 0.9)]) {
        expectNear(
          await colorAt(t, y),
          mix(rgb(_page), full, a),
          3,
          '$name alone $a',
        );
      }
    });

    testWidgets('$name glass that shares its fade', (t) async {
      const card = Color(0xFFFFD9A0);
      Widget onCard(Widget child) => ColoredBox(
        color: card,
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      );
      await show(
        t,
        Stack(
          children: [
            at(150, glass(tint: tint)),
            at(280, onCard(glass(tint: tint))),
            at(430, Opacity(opacity: 0.5, child: onCard(glass(tint: tint)))),
            Positioned.fill(
              child: Opacity(
                opacity: 0.5,
                child: Stack(
                  children: [
                    at(600, glass(tint: tint)),
                    at(700, glass(tint: tint)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
      expectNear(
        await colorAt(t, 450),
        mix(rgb(_page), await fullAt(t, 300, card), 0.5),
        5,
        '$name on a faded card',
      );
      for (final y in [600.0, 700.0]) {
        expectNear(
          await colorAt(t, y),
          mix(rgb(_page), await fullAt(t, 150, _page), 0.5),
          5,
          '$name in a full-screen fade',
        );
      }
    });

    testWidgets('$name glass on a page that fades as a whole', (t) async {
      const page = Color(0xFFB9D3F0);
      Widget screen(double a) => Opacity(
        opacity: a,
        child: ColoredBox(
          color: page,
          child: Stack(children: [at(400, glass(tint: tint))]),
        ),
      );
      await show(t, screen(1));
      final full = await fullAt(t, 400, page);
      await show(t, screen(0.5));
      expectNear(
        await colorAt(t, 400),
        mix(rgb(_page), full, 0.5),
        3,
        '$name on a fading page',
      );
    });

    testWidgets('$name glass follows a running fade', (t) async {
      final fade = AnimationController(vsync: const TestVSync(), value: 1);
      addTearDown(fade.dispose);
      await show(
        t,
        Stack(
          children: [
            at(
              300,
              FadeTransition(
                opacity: fade,
                child: glass(tint: tint),
              ),
            ),
          ],
        ),
      );
      final full = await fullAt(t, 300, _page);
      // Nothing rebuilds or repaints for these: only the fade's layer.
      for (final a in [0.6, 0.2, 1.0]) {
        fade.value = a;
        await t.pump();
        expectNear(
          await colorAt(t, 300),
          mix(rgb(_page), full, a),
          3,
          '$name while fading $a',
        );
      }
    });
  }
}
