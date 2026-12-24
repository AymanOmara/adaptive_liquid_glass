import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// Removal mid-press, values no slider expects and empty slots, on both
/// paths.
final _controls = <String, Widget Function()>{
  'GlassSlider': () => GlassSlider(value: 0.5, onChanged: (_) {}),
  'GlassSlider.compact': () =>
      GlassSlider.compact(value: 0.5, onChanged: (_) {}),
  'GlassRangeSlider': () => GlassRangeSlider(
    values: const GlassRangeValues(0.2, 0.8),
    onChanged: (_) {},
  ),
  'GlassSegmentedControl': () => GlassSegmentedControl<int>(
    segments: const [
      GlassSegment(value: 0, label: Text('A')),
      GlassSegment(value: 1, label: Text('B')),
    ],
    selected: 0,
    onChanged: (_) {},
  ),
  'GlassToggle': () => GlassToggle(value: false, onChanged: (_) {}),
  'GlassStepper': () => GlassStepper(value: 5, onChanged: (_) {}),
};

const _slot = Key('slot');

const _odd = <double>[double.nan, double.infinity, -5, 5];

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final MapEntry(key: name, value: build) in _controls.entries) {
    testWidgets(
      '$name removed mid-press',
      (t) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(SizedBox(key: _slot, width: 300, child: build())),
        );
        final gesture = await t.startGesture(t.getCenter(find.byKey(_slot)));
        await t.pump(const Duration(milliseconds: 50));
        await t.pumpWidget(appHost(const SizedBox()));
        await gesture.moveBy(const Offset(40, 0));
        await gesture.up();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );

    testWidgets(
      '$name removed mid-press, cancelled',
      (t) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(SizedBox(key: _slot, width: 300, child: build())),
        );
        final gesture = await t.startGesture(t.getCenter(find.byKey(_slot)));
        await t.pump(const Duration(milliseconds: 50));
        await t.pumpWidget(appHost(const SizedBox()));
        await gesture.cancel();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.android,
      }),
    );
  }

  for (final odd in _odd) {
    final cases = <String, Widget Function()>{
      'GlassSlider': () => GlassSlider(value: odd, onChanged: (_) {}),
      'GlassRangeSlider': () => GlassRangeSlider(
        values: GlassRangeValues(odd, odd),
        onChanged: (_) {},
      ),
      'GlassGauge': () => GlassGauge(value: odd),
      'GlassProgressIndicator': () => GlassProgressIndicator(value: odd),
      'GlassProgressIndicator.circular': () =>
          GlassProgressIndicator.circular(value: odd),
      'GlassStepper': () => GlassStepper(value: odd, onChanged: (_) {}),
    };
    for (final MapEntry(key: name, value: build) in cases.entries) {
      testWidgets(
        '$name with value $odd',
        (t) async {
          final semantics = t.ensureSemantics();
          shaderEnv();
          await t.pumpWidget(appHost(SizedBox(width: 300, child: build())));
          await t.pump(const Duration(seconds: 1));
          expect(t.takeException(), isNull);
          semantics.dispose();
        },
        variant: TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.android,
        }),
      );
    }
  }

  testWidgets('a slider announces an out-of-range value as its end', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(appHost(GlassSlider(value: 1.5, onChanged: (_) {})));
    expect(
      t.getSemantics(find.byType(GlassSlider)),
      isSemantics(value: '100%'),
    );
    semantics.dispose();
  }, variant: ios);

  for (final MapEntry(key: name, value: build) in _controls.entries) {
    for (final width in <double>[0, 6]) {
      testWidgets('$name in a $width wide slot', (t) async {
        shaderEnv();
        await t.pumpWidget(
          appHost(
            SizedBox(
              width: width,
              child: OverflowBox(
                // The stepper and toggle are fixed in size.
                maxWidth: name.contains('S') && !name.contains('Stepper')
                    ? width
                    : 200,
                child: build(),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }, variant: ios);
    }
  }

  testWidgets('sliders lay out in an unbounded row', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        Row(
          children: [
            GlassSlider(value: 0.5, onChanged: (_) {}),
            GlassRangeSlider(
              values: const GlassRangeValues(0, 1),
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    );
    expect(t.takeException(), isNull);
  }, variant: ios);
}
