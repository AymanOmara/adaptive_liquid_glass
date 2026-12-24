// Layouts on small and turned phones, found by test/stress.
import 'dart:async';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

const _small = Size(320, 568);
const _turned = Size(852, 320);

Future<BuildContext> _app(
  WidgetTester t,
  Size size, {
  double textScale = 1,
}) async {
  shaderEnv();
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(const MaterialApp(home: Scaffold()));
  return t.element(find.byType(Scaffold));
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('the time wheels fit a 320-pt wide phone', (t) async {
    final context = await _app(t, _small);
    unawaited(
      showGlassTimePicker(
        context: context,
        initialTime: const GlassTimeOfDay(hour: 9, minute: 41),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final period = t.getRect(find.text('AM').first);
    expect(period.right, lessThan(_small.width - 16));
  }, variant: ios);

  testWidgets('the picker sheet keeps its buttons small at large text', (
    t,
  ) async {
    final context = await _app(t, _small, textScale: 3);
    unawaited(
      showGlassTimePicker(
        context: context,
        initialTime: const GlassTimeOfDay(hour: 9, minute: 41),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final button in t.widgetList(find.byType(GlassButton))) {
      expect(t.getSize(find.byWidget(button)).width, lessThan(60));
    }
  }, variant: ios);

  testWidgets('a date range on a turned phone scrolls to its last week', (
    t,
  ) async {
    final context = await _app(t, _turned);
    unawaited(
      showGlassDateRangePicker(
        context: context,
        firstDate: DateTime(2026),
        lastDate: DateTime(2026, 12, 31),
        initialDateRange: DateTimeRange(
          start: DateTime(2026, 5, 4),
          end: DateTime(2026, 5, 6),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('31').last);
    await t.pumpAndSettle();
    expect(find.text('31').hitTestable(), findsWidgets);
  }, variant: ios);

  testWidgets('a popover survives a keyboard that leaves no room', (t) async {
    final context = await _app(t, _turned);
    unawaited(
      showGlassPopover<void>(
        context: context,
        builder: (_) =>
            const Padding(padding: EdgeInsets.all(16), child: Text('Popover')),
      ),
    );
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 310);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.getSize(find.text('Popover')).height, greaterThan(10));
  }, variant: ios);

  testWidgets('a Material text alert scrolls above the keyboard', (t) async {
    final context = await _app(t, _turned);
    unawaited(
      showGlassTextInputAlert(
        context: context,
        title: 'New item',
        message: 'Name it and say how many.',
        fields: const [
          GlassAlertTextField(placeholder: 'Name'),
          GlassAlertTextField(placeholder: 'Count'),
        ],
      ),
    );
    await t.pumpAndSettle();
    t.view.viewInsets = const FakeViewPadding(bottom: 160);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byType(EditableText).last);
    await t.pumpAndSettle();
    expect(find.byType(EditableText).last.hitTestable(), findsOneWidget);
  }, variant: android);

  testWidgets('more iPad tabs than fit scroll', (t) async {
    shaderEnv();
    t.view.physicalSize = const Size(768, 1024);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final picked = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: GlassScaffold(
          tabBar: GlassTabBar(
            items: [
              for (var i = 0; i < 6; i++)
                GlassTabBarItem(icon: Icons.star, label: 'A long tab title $i'),
            ],
            selectedIndex: 0,
            onSelected: picked.add,
            style: GlassTabBarStyle.sidebarAdaptable,
          ),
          body: const SizedBox.expand(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('A long tab title 5'));
    await t.pumpAndSettle();
    await t.tap(find.text('A long tab title 5'));
    expect(picked, [5]);
  }, variant: ios);

  testWidgets('rows in a GlassScaffold show their ripples on Android', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: GlassScaffold(
          body: ListView(
            children: [ListTile(title: const Text('Row'), onTap: () {})],
          ),
        ),
      ),
    );
    // ListTile reports a colour between it and its Material.
    expect(t.takeException(), isNull);
  }, variant: android);
}
