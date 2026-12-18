// Wirdi gap 2: a glass time picker with a Material fallback.
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

GlassTimeOfDay? _picked;
bool _done = false;

Future<void> _open(
  WidgetTester t, {
  bool? use24HourFormat,
  int minuteInterval = 1,
  GlassTimeOfDay initial = const GlassTimeOfDay(hour: 5, minute: 30),
}) async {
  _picked = null;
  _done = false;
  await t.pumpWidget(
    appHost(
      Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            _picked = await showGlassTimePicker(
              context: context,
              initialTime: initial,
              helpText: 'Morning reminder',
              use24HourFormat: use24HourFormat,
              minuteInterval: minuteInterval,
            );
            _done = true;
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  group('glass', () {
    testWidgets('a time wheel in a sheet; Done completes', (t) async {
      shaderEnv();
      final handle = t.ensureSemantics();
      await _open(t);
      expect(find.byType(GlassSheet), findsOneWidget);
      expect(find.text('Morning reminder'), findsOneWidget);
      final wheel = t.widget<GlassDateWheel>(find.byType(GlassDateWheel));
      expect(wheel.pickerMode, GlassDatePickerMode.time);
      expect(wheel.value.hour, 5);
      expect(wheel.value.minute, 30);
      t.semantics.performAction(
        find.semantics.byValue('30'),
        SemanticsAction.increase,
      );
      await t.pumpAndSettle();
      expect(_done, isFalse);
      await t.tap(find.bySemanticsLabel('Done'));
      await t.pumpAndSettle();
      expect(_picked, const GlassTimeOfDay(hour: 5, minute: 31));
      handle.dispose();
    }, variant: ios);

    testWidgets('Close completes with null', (t) async {
      shaderEnv();
      await _open(t);
      await t.tap(find.bySemanticsLabel('Close'));
      await t.pumpAndSettle();
      expect(_done, isTrue);
      expect(_picked, isNull);
    }, variant: ios);

    testWidgets('24-hour and minute steps reach the wheel', (t) async {
      shaderEnv();
      await _open(
        t,
        use24HourFormat: true,
        minuteInterval: 5,
        initial: const GlassTimeOfDay(hour: 17, minute: 43),
      );
      final wheel = t.widget<GlassDateWheel>(find.byType(GlassDateWheel));
      expect(wheel.use24HourFormat, isTrue);
      expect(wheel.minuteInterval, 5);
      expect(wheel.value.hour, 17);
      expect(wheel.value.minute, 40);
    }, variant: ios);
  });

  group('Material', () {
    testWidgets('showTimePicker; OK completes with the time', (t) async {
      shaderEnv();
      await _open(t);
      expect(find.byType(TimePickerDialog), findsOneWidget);
      expect(find.byType(GlassSheet), findsNothing);
      await t.tap(find.text('OK'));
      await t.pumpAndSettle();
      expect(_picked, const GlassTimeOfDay(hour: 5, minute: 30));
    }, variant: android);

    testWidgets('use24HourFormat reaches the dial', (t) async {
      shaderEnv();
      await _open(t, use24HourFormat: true);
      expect(
        MediaQuery.alwaysUse24HourFormatOf(
          t.element(find.byType(TimePickerDialog)),
        ),
        isTrue,
      );
    }, variant: android);
  });

  test('GlassTimeOfDay', () {
    const a = GlassTimeOfDay(hour: 5, minute: 7);
    expect(a.toString(), '05:07');
    expect(a.inMinutes, 307);
    expect(a.on(DateTime(2026, 12, 18)), DateTime(2026, 12, 18, 5, 7));
    expect(a.compareTo(const GlassTimeOfDay(hour: 6, minute: 0)), isNegative);
  });
}
