import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show host, iosEnv, mockNative;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump();
  }
}

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // A bar in an overlay entry counts as another page, so the scroll view rule
  // skips it, and a scroll alone re-measures nothing.
  testWidgets('glass scrolled under a shader bar in an overlay entry is '
      'shader glass', (t) async {
    iosEnv();
    mockNative(t);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final entries = [
      OverlayEntry(
        builder: (_) => SingleChildScrollView(
          controller: scroll,
          child: const Padding(
            padding: EdgeInsets.only(top: 1000, bottom: 1000),
            child: LiquidGlass(child: SizedBox(width: 90, height: 40)),
          ),
        ),
      ),
      OverlayEntry(
        builder: (_) => const Align(
          alignment: Alignment.bottomCenter,
          child: LiquidGlass(
            mode: GlassRenderMode.shader,
            child: SizedBox(height: 60, width: 400),
          ),
        ),
      ),
    ];
    addTearDown(() {
      for (final e in entries) {
        e
          ..remove()
          ..dispose();
      }
    });
    await t.pumpWidget(host(Overlay(initialEntries: entries)));
    await _settle(t);
    scroll.jumpTo(450);
    await _settle(t);
    // The premise: the glass now lies under the bar.
    final bar = t.getRect(find.byType(LiquidGlass).last);
    final glass = t.getRect(find.byType(LiquidGlass).first);
    expect(glass.top < bar.bottom && glass.bottom > bar.top, isTrue);
    expect(find.byType(UiKitView), findsNothing);
  }, variant: ios);
}
