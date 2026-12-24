import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    GlassPlatform.instance.debugReset();
    GlassProgram.instance.debugReset();
  });

  // Runs under `flutter test --enable-impeller`; shader filters need it.
  testWidgets(
    'a repaint beside unmoved glass keeps its filter',
    (t) async {
      GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
        platform: TargetPlatform.iOS,
        iosMajorVersion: 18,
        reduceTransparency: false,
        shaderSupported: true,
      );
      GlassProgram.instance.debugReset(skipLoad: true);
      await t.runAsync(
        () async => GlassProgram.instance.debugProgram =
            await ui.FragmentProgram.fromAsset('shaders/liquid_glass.frag'),
      );
      Widget tree({required Color beside, double left = 20}) => MediaQuery(
        data: MediaQueryData.fromView(t.view),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: beside)),
              Positioned(
                left: left,
                top: 20,
                child: const LiquidGlass(
                  mode: GlassRenderMode.shader,
                  child: SizedBox(width: 90, height: 40),
                ),
              ),
            ],
          ),
        ),
      );
      ui.ImageFilter? filter() =>
          t.layers.whereType<BackdropFilterLayer>().single.filter;

      await t.pumpWidget(tree(beside: const Color(0xFFFFFFFF)));
      await t.pump();
      final first = filter();
      await t.pumpWidget(tree(beside: const Color(0xFF000000)));
      expect(filter(), same(first));
      await t.pumpWidget(tree(beside: const Color(0xFF000000), left: 40));
      final moved = filter();
      expect(moved, isNot(same(first)));
      // Back again: the floats of the frame before last are sent anew.
      await t.pumpWidget(tree(beside: const Color(0xFF000000)));
      expect(filter(), isNot(same(moved)));
      await t.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    skip: !ui.ImageFilter.isShaderFilterSupported,
  );
}
