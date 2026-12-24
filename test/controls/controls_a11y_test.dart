import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// Keyboard and pointer audit of the controls, on both paths.
final _both = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});

Future<void> _key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

Widget _host(Widget child, [TextDirection direction = TextDirection.ltr]) =>
    appHost(
      Directionality(
        textDirection: direction,
        child: SizedBox(width: 300, child: child),
      ),
    );

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final direction in TextDirection.values) {
    final forward = direction == TextDirection.ltr
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;

    testWidgets('Tab reaches a slider and arrows step it, $direction', (
      t,
    ) async {
      shaderEnv();
      var value = 0.5;
      final ends = <double>[];
      await t.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) => GlassSlider(
              value: value,
              divisions: 10,
              onChanged: (v) => setState(() => value = v),
              onChangeEnd: ends.add,
            ),
          ),
          direction,
        ),
      );
      await _key(t, LogicalKeyboardKey.tab);
      await _key(t, forward);
      expect(value, closeTo(0.6, 1e-9));
      await _key(t, LogicalKeyboardKey.arrowDown);
      expect(value, closeTo(0.5, 1e-9));
      expect(ends, hasLength(2));
    }, variant: ios);

    testWidgets('Tab reaches each range thumb, $direction', (t) async {
      shaderEnv();
      var values = const GlassRangeValues(0.2, 0.8);
      await t.pumpWidget(
        _host(
          StatefulBuilder(
            builder: (context, setState) => GlassRangeSlider(
              values: values,
              divisions: 10,
              onChanged: (v) => setState(() => values = v),
            ),
          ),
          direction,
        ),
      );
      await _key(t, LogicalKeyboardKey.tab);
      await _key(t, forward);
      expect(values.start, closeTo(0.3, 1e-9));
      await _key(t, LogicalKeyboardKey.tab);
      await _key(t, forward);
      expect(values.end, closeTo(0.9, 1e-9));
    }, variant: ios);
  }

  testWidgets('a disabled slider takes no focus', (t) async {
    shaderEnv();
    await t.pumpWidget(_host(const GlassSlider(value: 0.5, onChanged: null)));
    await _key(t, LogicalKeyboardKey.tab);
    final focus = FocusManager.instance.primaryFocus;
    expect(focus is FocusScopeNode, isTrue, reason: '$focus');
  }, variant: ios);

  testWidgets('Tab and Enter/Space pick a segment', (t) async {
    shaderEnv();
    var selected = 0;
    await t.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => GlassSegmentedControl<int>(
            segments: const [
              GlassSegment(value: 0, label: Text('A')),
              GlassSegment(value: 1, label: Text('B')),
              GlassSegment(value: 2, label: Text('C')),
            ],
            selected: selected,
            onChanged: (v) => setState(() => selected = v),
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.tab);
    await _key(t, LogicalKeyboardKey.tab);
    await _key(t, LogicalKeyboardKey.space);
    expect(selected, 1);
    await _key(t, LogicalKeyboardKey.arrowRight);
    await _key(t, LogicalKeyboardKey.enter);
    expect(selected, 2);
  }, variant: _both);

  testWidgets('the stepper takes Tab, Space and arrows', (t) async {
    shaderEnv();
    var value = 5.0;
    await t.pumpWidget(
      _host(
        Center(
          child: StatefulBuilder(
            builder: (context, setState) => GlassStepper(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );
    await _key(t, LogicalKeyboardKey.tab);
    await _key(t, LogicalKeyboardKey.space);
    expect(value, 4);
    await _key(t, LogicalKeyboardKey.tab);
    await _key(t, LogicalKeyboardKey.enter);
    expect(value, 5);
    await _key(t, LogicalKeyboardKey.arrowUp);
    expect(value, 6);
    await _key(t, LogicalKeyboardKey.arrowDown);
    expect(value, 5);
  }, variant: ios);

  // Enter is a ButtonActivateIntent on the web.
  final activatable = <String, Widget Function(VoidCallback)>{
    'GlassToggle': (f) => GlassToggle(value: false, onChanged: (_) => f()),
    'GlassButton': (f) => GlassButton(onPressed: f, child: const Text('Go')),
    'GlassButton plain': (f) => GlassButton(
      onPressed: f,
      style: GlassButtonStyle.plain,
      child: const Text('Go'),
    ),
  };
  for (final MapEntry(key: name, value: build) in activatable.entries) {
    testWidgets('$name answers ButtonActivateIntent', (t) async {
      shaderEnv();
      var count = 0;
      await t.pumpWidget(_host(Center(child: build(() => count++))));
      await _key(t, LogicalKeyboardKey.tab);
      Actions.invoke(
        FocusManager.instance.primaryFocus!.context!,
        const ButtonActivateIntent(),
      );
      await t.pumpAndSettle();
      expect(count, 1);
      // Material's Switch leaves Enter to the web's Space-only checkboxes.
    }, variant: name == 'GlassToggle' ? ios : _both);
  }

  final hoverable = <String, Widget Function()>{
    'GlassSlider': () => GlassSlider(value: 0.5, onChanged: (_) {}),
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
    'GlassToggle': () =>
        Center(child: GlassToggle(value: false, onChanged: (_) {})),
    'GlassStepper': () =>
        Center(child: GlassStepper(value: 5, onChanged: (_) {})),
    'GlassPageControl': () => Center(
      child: GlassPageControl(count: 3, currentPage: 0, onPageChanged: (_) {}),
    ),
  };
  for (final MapEntry(key: name, value: build) in hoverable.entries) {
    testWidgets('$name shows the click cursor', (t) async {
      shaderEnv();
      await t.pumpWidget(_host(build()));
      final type = switch (name) {
        'GlassSlider' => GlassSlider,
        'GlassRangeSlider' => GlassRangeSlider,
        'GlassSegmentedControl' => GlassSegmentedControl<int>,
        'GlassToggle' => GlassToggle,
        'GlassStepper' => GlassStepper,
        _ => GlassPageControl,
      };
      final box = t.getRect(find.byType(type));
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      // A quarter in: over a segment or a stepper half, not its divider.
      await mouse.moveTo(
        name == 'GlassToggle' || name == 'GlassPageControl'
            ? box.center
            : Offset(box.left + box.width / 4, box.center.dy),
      );
      await t.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
      );
      await mouse.removePointer();
    }, variant: ios);
  }

  testWidgets('a Material segment label is named once', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      _host(
        GlassSegmentedControl<int>(
          segments: const [
            GlassSegment(value: 0, label: Text('S'), semanticLabel: 'Small'),
            GlassSegment(value: 1, label: Text('L'), semanticLabel: 'Large'),
          ],
          selected: 0,
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.semantics.byLabel('S'), findsNothing);
    semantics.dispose();
  }, variant: android);
}
