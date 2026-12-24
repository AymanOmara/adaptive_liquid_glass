import 'dart:ui' as ui;

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('off iOS a symbol shows its fallback icon', (t) async {
    await t.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: GlassSymbol('house.fill', fallback: CupertinoIcons.house_fill),
      ),
    );
    expect(find.byIcon(CupertinoIcons.house_fill), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('on iOS an unknown symbol keeps its fallback', (t) async {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('adaptive_liquid_glass'),
      (call) async => call.method == 'symbol' ? null : <String, Object?>{},
    );
    await t.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: GlassSymbol('no.such.symbol', fallback: CupertinoIcons.gear),
      ),
    );
    await t.pump();
    expect(find.byIcon(CupertinoIcons.gear), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a symbol drawn before shows at once, with no fallback frame', (
    t,
  ) async {
    final png = await t.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint());
      final image = await recorder.endRecording().toImage(4, 4);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    });
    const channel = MethodChannel('adaptive_liquid_glass');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method != 'symbol'
          ? <String, Object?>{}
          : <String, Object?>{
              'png': png,
              'width': 4.0,
              'height': 4.0,
              'alignLeft': 0.0,
              'alignTop': 0.0,
              'alignRight': 0.0,
              'alignBottom': 0.0,
            },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    Widget symbols(int n) => Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (var i = 0; i < n; i++)
            const GlassSymbol('star.test', fallback: CupertinoIcons.star),
        ],
      ),
    );
    await t.pumpWidget(symbols(1));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pump();
    expect(find.byType(RawImage), findsOneWidget);
    // Another copy (the tabs under a tab bar's lens).
    await t.pumpWidget(symbols(2));
    expect(find.byType(RawImage), findsNWidgets(2));
    expect(find.byIcon(CupertinoIcons.star), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a symbol tab item keeps its label', (t) async {
    final item = GlassTabBarItem.symbol(
      'music.note',
      fallback: CupertinoIcons.music_note,
      label: 'Music',
    );
    expect(item.label, 'Music');
    expect(item.iconWidget, isNotNull);
    expect(item.icon, isNull);
  });
}
