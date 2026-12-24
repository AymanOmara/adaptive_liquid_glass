import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/src/foreground/glass_backdrop_source.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts how often its pixels are read back.
class _Counted extends RenderRepaintBoundary {
  int captures = 0;

  @override
  Future<ui.Image> toImage({double pixelRatio = 1.0}) {
    captures++;
    return super.toImage(pixelRatio: pixelRatio);
  }
}

class _Source extends SingleChildRenderObjectWidget {
  const _Source({super.child});

  @override
  _Counted createRenderObject(BuildContext context) => _Counted();
}

void main() {
  const left = Rect.fromLTWH(0, 0, 400, 600);
  const right = Rect.fromLTWH(400, 0, 400, 600);

  Widget page(Color a, Color b) => Directionality(
    textDirection: TextDirection.ltr,
    child: _Source(
      child: Row(
        children: [
          Expanded(
            child: ColoredBox(color: a, child: const SizedBox.expand()),
          ),
          Expanded(
            child: ColoredBox(color: b, child: const SizedBox.expand()),
          ),
        ],
      ),
    ),
  );
  const white = Color(0xFFFFFFFF), black = Color(0xFF000000);

  testWidgets('groups sampling together share one readback', (t) async {
    await t.pumpWidget(page(white, black));
    final source = t.renderObject<_Counted>(find.byType(_Source));
    await t.runAsync(() async {
      final both = await Future.wait([
        sampleLuminance(source, left),
        sampleLuminance(source, right),
        sampleLuminance(source, left),
      ]);
      expect(both, [closeTo(1, 1e-9), 0, closeTo(1, 1e-9)]);
      expect(source.captures, 1);
      // A video changes without a frame: nothing is kept once read.
      await sampleLuminance(source, left);
      expect(source.captures, 2);
    });
  });

  testWidgets('a readback is not shared across a new frame', (t) async {
    await t.pumpWidget(page(white, black));
    final source = t.renderObject<_Counted>(find.byType(_Source));
    final before = sampleLuminance(source, left);
    await t.pumpWidget(page(black, white));
    final after = sampleLuminance(source, left);
    expect(source.captures, 2);
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
    expect(await before, closeTo(1, 1e-9));
    expect(await after, 0);
  });
}
