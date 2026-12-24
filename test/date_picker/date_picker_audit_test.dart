import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _localised(Locale locale, Widget child) => MaterialApp(
  locale: locale,
  supportedLocales: [locale],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: Center(child: child)),
);

Widget _calendar(DateTime selected, DateTime first, DateTime last) =>
    GlassCalendar(
      selected: selected,
      firstDate: first,
      lastDate: last,
      onSelected: (_) {},
    );

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final style in [
    GlassDatePickerStyle.compact,
    GlassDatePickerStyle.graphical,
  ]) {
    testWidgets('Material $style takes a value outside the bounds', (t) async {
      shaderEnv();
      await t.pumpWidget(
        appHost(
          GlassDatePicker(
            value: DateTime(2030, 5, 5),
            firstDate: DateTime(2020),
            lastDate: DateTime(2026, 12, 31),
            style: style,
            onChanged: (_) {},
          ),
        ),
      );
      if (style == GlassDatePickerStyle.compact) {
        await t.tap(find.text('May 5, 2030'));
        await t.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOne);
      }
      expect(t.takeException(), isNull);
    }, variant: android);
  }

  testWidgets('a range outside the bounds still opens the picker', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassDateRangePicker(
          value: DateTimeRange(
            start: DateTime(2019, 5, 5),
            end: DateTime(2019, 5, 9),
          ),
          firstDate: DateTime(2020),
          lastDate: DateTime(2026, 12, 31),
          onChanged: (_) {},
        ),
      ),
    );
    await t.tap(find.textContaining('May 5'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byType(GlassCalendar), findsOne);
  }, variant: ios);

  testWidgets('the Material time dialog follows use24HourFormat', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassDatePicker(
          value: DateTime(2026, 5, 5, 13, 5),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          pickerMode: GlassDatePickerMode.time,
          use24HourFormat: true,
          onChanged: (_) {},
        ),
      ),
    );
    await t.tap(find.text('13:05'));
    await t.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOne);
    expect(find.text('PM'), findsNothing);
  }, variant: android);

  testWidgets('a 24-hour locale gets 24-hour wheels', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _localised(
        const Locale('de'),
        GlassDateWheel(
          value: DateTime(2026, 5, 5, 13, 5),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          pickerMode: GlassDatePickerMode.time,
          onChanged: (_) {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(GlassWheelPicker<int>), findsNWidgets(2));
  }, variant: ios);

  testWidgets('new bounds turn the calendar to a month inside them', (t) async {
    shaderEnv();
    final selected = DateTime(2026, 5, 5);
    await t.pumpWidget(
      appHost(_calendar(selected, DateTime(2020), DateTime(2030))),
    );
    await t.pumpWidget(
      appHost(_calendar(selected, DateTime(2027, 3, 10), DateTime(2030))),
    );
    expect(find.text('March 2027'), findsOne);
    await t.pumpWidget(
      appHost(_calendar(selected, DateTime(2020), DateTime(2025, 2, 10))),
    );
    expect(find.text('February 2025'), findsOne);
  }, variant: ios);

  testWidgets('a day reads as its full date', (t) async {
    final handle = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(_calendar(DateTime(2026, 5, 5), DateTime(2020), DateTime(2030))),
    );
    expect(find.bySemanticsLabel('Wednesday, May 6, 2026'), findsOne);
    expect(
      t.getSemantics(find.bySemanticsLabel('Wednesday, May 6, 2026')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  }, variant: ios);

  testWidgets('Arabic weekday names fit their columns', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _localised(
        const Locale('ar'),
        _calendar(DateTime(2026, 5, 5), DateTime(2020), DateTime(2030)),
      ),
    );
    await t.pumpAndSettle();
    final monday = find.text('الاثنين');
    expect(monday, findsOne);
    expect(t.renderObject<RenderParagraph>(monday).didExceedMaxLines, isFalse);
  }, variant: ios);

  testWidgets("the sheet's Done button is localised", (t) async {
    final handle = t.ensureSemantics();
    shaderEnv();
    late BuildContext context;
    await t.pumpWidget(
      _localised(
        const Locale('ar'),
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    showGlassTimePicker(
      context: context,
      initialTime: const GlassTimeOfDay(hour: 9, minute: 0),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Done'), findsNothing);
    expect(
      find.bySemanticsLabel(MaterialLocalizations.of(context).okButtonLabel),
      findsOne,
    );
    handle.dispose();
  }, variant: ios);
}
