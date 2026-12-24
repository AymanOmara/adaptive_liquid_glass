import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Shader glass hanging off the screen is as bright as glass in the middle of
/// it, as iOS's own is (iOS 26.4: 240 of 255 at every edge over grey 204).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() => GlassProgram.instance.load());

  testWidgets('small glass past a screen edge keeps its brightness', (t) async {
    final dpr = t.view.devicePixelRatio;
    final screen = t.view.physicalSize / dpr;
    const chip = Size(120, 34);
    final middle = Rect.fromCenter(
      center: screen.center(Offset.zero),
      width: chip.width,
      height: chip.height,
    );
    final chips = {
      'middle': middle,
      for (final shown in [12.0, 30.0, 60.0]) ...{
        'left $shown': Offset(shown - chip.width, 100 + shown * 4) & chip,
        'right $shown': Offset(screen.width - shown, 100 + shown * 4) & chip,
      },
      'bottom': Offset(140, screen.height - 12) & chip,
    };
    final key = GlobalKey();
    await t.pumpWidget(
      MediaQuery.fromView(
        view: t.view,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: Color(0xFFCCCCCC)),
                ),
                for (final rect in chips.values)
                  Positioned.fromRect(
                    rect: rect,
                    child: const LiquidGlass(
                      mode: GlassRenderMode.shader,
                      shape: GlassShape.capsule(),
                      child: SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: dpr);
    final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final found = {
      for (final MapEntry(key: name, value: rect) in chips.entries)
        name: () {
          // The middle of the part on screen.
          final p = rect.intersect(Offset.zero & screen).center * dpr;
          return data.getUint8((p.dy.floor() * image.width + p.dx.floor()) * 4);
        }(),
    };
    // ignore: avoid_print
    print('EDGE $found');
    final want = found['middle']!;
    expect(want, greaterThan(230), reason: 'no glass drawn: $found');
    for (final MapEntry(key: name, value: level) in found.entries) {
      expect(level, closeTo(want, 3), reason: '$name of $found');
    }
  });
}
