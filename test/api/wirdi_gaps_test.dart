// Wirdi gaps 3, 4, 6–12 and 14, each on the glass path and its Material
// fallback.
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final (name, variant) in [('glass', ios), ('Material', android)]) {
    group(name, () {
      testWidgets('7: GlassSegment.text takes a string', (t) async {
        shaderEnv();
        var picked = 'day';
        await t.pumpWidget(
          appHost(
            StatefulBuilder(
              builder: (context, setState) => GlassSegmentedControl<String>(
                segments: [
                  GlassSegment.text(value: 'day', text: 'Day'),
                  GlassSegment.text(value: 'week', text: 'Week'),
                ],
                selected: picked,
                onChanged: (v) => setState(() => picked = v),
              ),
            ),
          ),
        );
        await t.tap(find.text('Week'));
        await t.pumpAndSettle();
        expect(picked, 'week');
      }, variant: variant);

      testWidgets('8: onClear apart from onChanged', (t) async {
        shaderEnv();
        final controller = TextEditingController(text: 'yasin');
        addTearDown(controller.dispose);
        var cleared = 0;
        final changes = <String>[];
        await t.pumpWidget(
          appHost(
            GlassSearchField(
              controller: controller,
              onChanged: changes.add,
              onClear: () => cleared++,
            ),
          ),
        );
        await t.tap(
          name == 'glass'
              ? find.bySemanticsLabel('Clear')
              : find.byIcon(Icons.close),
        );
        await t.pump();
        expect(cleared, 1);
        expect(changes, ['']);
        expect(controller.text, isEmpty);
      }, variant: variant);

      testWidgets('10: GlassActivityIndicator.fit fills a small box', (
        t,
      ) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(
            const SizedBox.square(
              dimension: 14,
              child: GlassActivityIndicator.fit(),
            ),
          ),
        );
        final size = t.getSize(find.byType(GlassActivityIndicator));
        expect(size.width, lessThanOrEqualTo(14));
        expect(t.takeException(), isNull);
      }, variant: variant);

      testWidgets('12: showGlassValueAlert returns the action value', (
        t,
      ) async {
        shaderEnv();
        int? result;
        await t.pumpWidget(
          appHost(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async => result = await showGlassValueAlert<int>(
                  context: context,
                  title: 'Speed',
                  icon: const Icon(Icons.speed),
                  actions: const [
                    GlassDialogAction(label: 'Normal', value: 1),
                    GlassDialogAction(label: 'Fast', value: 2),
                  ],
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await t.tap(find.text('Open'));
        await t.pumpAndSettle();
        expect(find.byIcon(Icons.speed), findsOneWidget);
        await t.tap(find.text('Fast'));
        await t.pumpAndSettle();
        expect(result, 2);
      }, variant: variant);

      testWidgets('3: progress bar and ring take a track colour and size', (
        t,
      ) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 200,
                  child: GlassProgressIndicator(
                    value: 0.3,
                    trackColor: Color(0xFFDDDDDD),
                    strokeWidth: 8,
                  ),
                ),
                GlassProgressIndicator.circular(
                  value: 0.6,
                  size: 48,
                  strokeWidth: 5,
                  trackColor: Color(0xFFDDDDDD),
                ),
                GlassProgressIndicator.circular(size: 24),
              ],
            ),
          ),
        );
        expect(t.takeException(), isNull);
        final ring = find.byType(GlassProgressIndicator).at(1);
        expect(t.getSize(ring).width, moreOrLessEquals(48, epsilon: 1));
      }, variant: variant);

      testWidgets('6: tapping the switch row flips it', (t) async {
        shaderEnv();
        var on = false;
        await t.pumpWidget(
          appHost(
            StatefulBuilder(
              builder: (context, setState) => GlassToggleListTile(
                title: const Text('Reminders'),
                subtitle: const Text('After each prayer'),
                leading: const Icon(Icons.alarm),
                value: on,
                onChanged: (v) => setState(() => on = v),
              ),
            ),
          ),
        );
        await t.tap(find.text('Reminders'));
        await t.pumpAndSettle();
        expect(on, isTrue);
        expect(
          find.byType(name == 'glass' ? GlassToggle : SwitchListTile),
          findsOneWidget,
        );
      }, variant: variant);

      testWidgets('4: GlassMenuButton.custom opens from its own child', (
        t,
      ) async {
        shaderEnv();
        final picks = <double>[];
        await t.pumpWidget(
          appHost(
            GlassMenuButton.custom(
              builder: (context, open) =>
                  TextButton(onPressed: open, child: const Text('1.5x')),
              items: [
                for (final s in [1.0, 1.5, 2.0])
                  GlassMenuItem(
                    label: '${s}x',
                    checked: s == 1.5,
                    onSelected: () => picks.add(s),
                  ),
              ],
            ),
          ),
        );
        await t.tap(find.text('1.5x'));
        await t.pumpAndSettle();
        await t.tap(find.text('2.0x'));
        await t.pumpAndSettle();
        expect(picks, [2.0]);
      }, variant: variant);

      testWidgets('9: compact slider fits a 24-point host', (t) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(
            SizedBox(
              width: 240,
              height: 24,
              child: GlassSlider.compact(value: 0.5, onChanged: (_) {}),
            ),
          ),
        );
        expect(t.takeException(), isNull);
        expect(
          t.getSize(find.byType(GlassSlider)).height,
          lessThanOrEqualTo(24),
        );
      }, variant: variant);
    });
  }

  testWidgets('9: the glass slider shows its label while dragged', (t) async {
    shaderEnv();
    var value = 0.5;
    await t.pumpWidget(
      appHost(
        SizedBox(
          width: 300,
          child: StatefulBuilder(
            builder: (context, setState) => GlassSlider(
              value: value,
              label: '${(value * 100).round()}',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );
    expect(find.text('50'), findsNothing);
    final gesture = await t.startGesture(t.getCenter(find.byType(GlassSlider)));
    await gesture.moveBy(const Offset(30, 0));
    await t.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^\d+$')), findsOneWidget);
    await gesture.up();
    await t.pumpAndSettle();
  }, variant: ios);

  testWidgets('9: the Material slider gets the label', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(GlassSlider(value: 0.5, label: '50', onChanged: (_) {})),
    );
    expect(t.widget<Slider>(find.byType(Slider)).label, '50');
  }, variant: android);

  testWidgets('11: showGlassToastOn takes a navigator, no context', (t) async {
    shaderEnv();
    final key = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    final handle = showGlassToastOn(key.currentState!, message: 'Saved');
    await t.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    handle.dismiss();
    await t.pumpAndSettle();
  }, variant: ios);

  test('14: GlassRangeValues is the range type the package takes', () {
    const range = GlassRangeValues(10, 20);
    expect(range.start, 10);
    expect(range.end, 20);
  });
}
