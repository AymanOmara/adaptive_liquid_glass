// The demo runs on flutter/material, as Wirdi does.
// ignore_for_file: deprecated_member_use

import 'package:adaptive_liquid_glass/glass_testing.dart';
import 'package:adaptive_liquid_glass_example/wirdi_gaps_demo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(GlassTesting.reset);

  // The page has spinners that never stop, so pumpAndSettle never returns.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester t, String label, {double by = 200}) async {
    await t.scrollUntilVisible(
      find.text(label),
      by,
      scrollable: find.byType(Scrollable).first,
    );
    await t.tap(find.text(label));
    await settle(t);
  }

  String result(WidgetTester t) =>
      t.widget<Text>(find.byKey(const Key('result'))).data!;

  testWidgets(
    'the Wirdi gaps page works',
    (t) async {
      GlassTesting.setUp(iosMajorVersion: 18);
      t.view.physicalSize = const Size(1170, 2532);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);

      await t.pumpWidget(const WirdiGapsApp());
      await settle(t);
      expect(t.takeException(), isNull);

      await open(t, 'Rename (one field, max 20)');
      await t.tap(find.text('OK'));
      await settle(t);
      expect(result(t), 'Prompt returned: Morning wird');

      await open(t, 'Remind me in…');
      await t.tap(find.text('1 hour'));
      await settle(t);
      expect(result(t), 'Value alert returned: 60');

      await open(t, 'Toast with showGlassToastOn');
      expect(find.text('Saved with no context'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await settle(t);

      await open(t, 'Open a 60-row sheet', by: -200);
      expect(find.text('Surah 1'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
