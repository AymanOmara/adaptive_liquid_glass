import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// Keyboard, semantics and large text audit of chips, toasts, buttons,
/// gauges and indicators.
final _both = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});

Future<void> _key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

/// A 320 pt wide app at [scale] text size.
Widget _narrow(Widget child, {double scale = 3.1, bool accessible = false}) =>
    MaterialApp(
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          accessibleNavigation: accessible,
        ),
        child: app!,
      ),
      home: Scaffold(
        body: Center(child: SizedBox(width: 320, child: child)),
      ),
    );

Future<void> _toast(
  WidgetTester t, {
  required String label,
  VoidCallback? onPressed,
  double scale = 1,
  bool accessible = false,
}) async {
  await t.pumpWidget(
    _narrow(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => showGlassToast(
            context,
            message: 'Message moved to the archive folder',
            icon: Icons.check,
            action: GlassToastAction(
              label: label,
              onPressed: onPressed ?? () {},
            ),
          ),
          child: const Text('Open'),
        ),
      ),
      scale: scale,
      accessible: accessible,
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final selectable in [true, false]) {
    testWidgets('the keyboard deletes a chip, selectable: $selectable', (
      t,
    ) async {
      shaderEnv();
      var deleted = 0;
      await t.pumpWidget(
        appHost(
          GlassChip(
            label: 'Tag',
            onSelected: selectable ? (_) {} : null,
            onDeleted: () => deleted++,
          ),
        ),
      );
      await _key(t, LogicalKeyboardKey.tab);
      if (selectable) await _key(t, LogicalKeyboardKey.tab);
      await _key(t, LogicalKeyboardKey.enter);
      expect(deleted, 1);
    }, variant: ios);
  }

  testWidgets('the keyboard reaches a toast action', (t) async {
    shaderEnv();
    var undone = 0;
    await _toast(t, label: 'Undo', onPressed: () => undone++);
    for (var i = 0; i < 4 && undone == 0; i++) {
      await _key(t, LogicalKeyboardKey.tab);
      final focused = FocusManager.instance.primaryFocus!.context!;
      if (focused.findAncestorWidgetOfExactType<TextButton>() == null) {
        await _key(t, LogicalKeyboardKey.enter);
      }
    }
    expect(undone, 1);
  }, variant: ios);

  testWidgets('an action toast waits for a screen reader', (t) async {
    shaderEnv();
    await _toast(t, label: 'Undo', accessible: true);
    await t.pump(const Duration(seconds: 30));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
  }, variant: ios);

  testWidgets('a long toast action fits at large text', (t) async {
    shaderEnv();
    await _toast(t, label: 'Try again now', scale: 3.1);
    expect(t.takeException(), isNull);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
  }, variant: ios);

  final large = <String, Widget Function()>{
    'GlassChip': () => GlassChip(
      label: 'Favourites',
      subtitle: '1,204 photos',
      icon: Icons.star,
      onSelected: (_) {},
      onDeleted: () {},
    ),
    'GlassGauge': () => const GlassGauge(
      value: 0.5,
      label: Text('Battery level'),
      currentValueLabel: Text('50 percent'),
      minimumValueLabel: Text('0'),
      maximumValueLabel: Text('100'),
    ),
    'GlassPageControl': () =>
        const Center(child: GlassPageControl(count: 40, currentPage: 3)),
    'GlassSegmentedControl': () => GlassSegmentedControl<int>(
      segments: const [
        GlassSegment(value: 0, label: Text('Everything')),
        GlassSegment(value: 1, label: Text('Unread messages')),
      ],
      selected: 0,
      onChanged: (_) {},
    ),
    'GlassButton': () => GlassButton(
      onPressed: () {},
      child: const Text('Save all of the changes now'),
    ),
  };
  for (final MapEntry(key: name, value: build) in large.entries) {
    testWidgets('$name fits 320 pt at 3.1x text', (t) async {
      shaderEnv();
      await t.pumpWidget(_narrow(build()));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }, variant: _both);
  }

  testWidgets('a gauge is named and valued once', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        const GlassGauge(
          value: 0.55,
          label: Text('Temperature'),
          currentValueLabel: Text('72°'),
        ),
      ),
    );
    expect(find.semantics.byLabel(RegExp('Temperature')), findsOne);
    expect(
      find.semantics.byLabel(RegExp('Temperature')),
      findsOne,
      reason: 'named once',
    );
    expect(find.semantics.byValue('72°'), findsOne);
    semantics.dispose();
  }, variant: _both);

  testWidgets('a stopped activity indicator reports no progress', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        const GlassActivityIndicator(animating: false, semanticLabel: 'Sync'),
      ),
    );
    expect(find.semantics.byValue('0%'), findsNothing);
    semantics.dispose();
  }, variant: _both);

  for (final value in [double.nan, -1.0]) {
    testWidgets('progress $value reads 0%', (t) async {
      final semantics = t.ensureSemantics();
      shaderEnv();
      await t.pumpWidget(appHost(GlassProgressIndicator(value: value)));
      await t.pumpAndSettle();
      expect(find.semantics.byValue('0%'), findsOne);
      semantics.dispose();
    }, variant: _both);
  }

  testWidgets('a named Material FAB keeps its focus and tooltip', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassFloatingActionButton(
          onPressed: () {},
          icon: Icons.add,
          semanticLabel: 'New note',
          tooltip: 'Compose',
        ),
      ),
    );
    expect(
      t.getSemantics(find.byType(FloatingActionButton)),
      isSemantics(
        label: 'New note',
        tooltip: 'Compose',
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  }, variant: android);

  testWidgets('a glass FAB is named by its tooltip', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassFloatingActionButton(
          onPressed: () {},
          icon: Icons.add,
          tooltip: 'Compose',
        ),
      ),
    );
    expect(find.semantics.byLabel('Compose'), findsOne);
    semantics.dispose();
  }, variant: ios);

  testWidgets('a gauge keeps the name of a label that is not text', (t) async {
    final semantics = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        const GlassGauge(value: 0.5, label: Row(children: [Text('Fuel')])),
      ),
    );
    expect(find.semantics.byLabel(RegExp('Fuel')), findsOne);
    semantics.dispose();
  }, variant: _both);

  for (final direction in TextDirection.values) {
    testWidgets('many dots still page by halves, $direction', (t) async {
      shaderEnv();
      final picked = <int>[];
      await t.pumpWidget(
        appHost(
          Directionality(
            textDirection: direction,
            child: SizedBox(
              width: 200,
              child: GlassPageControl(
                count: 40,
                currentPage: 3,
                onPageChanged: picked.add,
              ),
            ),
          ),
        ),
      );
      final box = t.getRect(find.byType(GlassPageControl));
      await t.tapAt(Offset(box.right - 40, box.center.dy));
      await t.tapAt(Offset(box.left + 40, box.center.dy));
      expect(picked, direction == TextDirection.ltr ? [4, 2] : [2, 4]);
    }, variant: ios);
  }
}
