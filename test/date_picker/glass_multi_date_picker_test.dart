import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_colors.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

final _first = DateTime(2026);
final _last = DateTime(2026, 12, 31);

/// A picker that keeps its own set, so taps show up.
class _Host extends StatefulWidget {
  const _Host({required this.initial, required this.log});

  final Set<DateTime> initial;
  final List<Set<DateTime>> log;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Set<DateTime> days = widget.initial;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 360,
    child: GlassMultiDatePicker(
      value: days,
      firstDate: _first,
      lastDate: _last,
      firstDayOfWeek: 0,
      onChanged: (d) {
        widget.log.add(d);
        setState(() => days = d);
      },
    ),
  );
}

/// A chip's text for [d].
String _label(DateTime d) =>
    const DefaultMaterialLocalizations().formatMediumDate(d);

/// The day cell showing [n] in the calendar.
Finder _day(int n) => find.text('$n');

/// The decoration of [n]'s circle, null when it has none.
ShapeDecoration? _circle(WidgetTester t, int n) {
  final box = t.widget<Container>(
    find.ancestor(of: _day(n), matching: find.byType(Container)).first,
  );
  return box.decoration as ShapeDecoration?;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('opens on the earliest picked day and circles each one', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(
        _Host(initial: {DateTime(2026, 9, 20), DateTime(2026, 9, 3)}, log: []),
      ),
    );
    expect(find.textContaining('September'), findsOneWidget);
    expect(_circle(t, 3), isNotNull);
    expect(_circle(t, 20), isNotNull);
    expect(_circle(t, 10), isNull);
    // Picked days take the solid circle and a white number.
    expect(_circle(t, 3)!.color!.a, 1);
    expect(t.widget<Text>(_day(3)).style!.color, GlassColors.white);
  }, variant: ios);

  testWidgets('a tap adds a day and a second tap removes it', (t) async {
    shaderEnv();
    final log = <Set<DateTime>>[];
    await t.pumpWidget(
      plainHost(_Host(initial: {DateTime(2026, 9, 3)}, log: log)),
    );
    await t.tap(_day(15));
    await t.pump();
    expect(log.last, {DateTime(2026, 9, 3), DateTime(2026, 9, 15)});
    expect(_circle(t, 15), isNotNull);
    await t.tap(_day(3));
    await t.pump();
    expect(log.last, {DateTime(2026, 9, 15)});
    expect(_circle(t, 3), isNull);
  }, variant: ios);

  testWidgets('reports days at midnight even when given times', (t) async {
    shaderEnv();
    final log = <Set<DateTime>>[];
    await t.pumpWidget(
      plainHost(_Host(initial: {DateTime(2026, 9, 3, 14, 30)}, log: log)),
    );
    expect(_circle(t, 3), isNotNull);
    await t.tap(_day(4));
    await t.pump();
    expect(log.last, {DateTime(2026, 9, 3), DateTime(2026, 9, 4)});
  }, variant: ios);

  testWidgets('null onChanged ignores taps', (t) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(
        SizedBox(
          width: 360,
          child: GlassMultiDatePicker(
            value: {DateTime(2026, 9, 3)},
            firstDate: _first,
            lastDate: _last,
            onChanged: null,
          ),
        ),
      ),
    );
    await t.tap(_day(10), warnIfMissed: false);
    await t.pump();
    expect(_circle(t, 10), isNull);
  }, variant: ios);

  testWidgets('right to left: the week runs from the right', (t) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(
        _Host(initial: {DateTime(2026, 9, 3)}, log: []),
        direction: TextDirection.rtl,
      ),
    );
    expect(t.getCenter(_day(1)).dx, greaterThan(t.getCenter(_day(2)).dx));
  }, variant: ios);

  testWidgets('dark mode keeps white numbers on picked days', (t) async {
    shaderEnv();
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.dark),
        child: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: plainHost(_Host(initial: {DateTime(2026, 9, 3)}, log: [])),
        ),
      ),
    );
    expect(t.widget<Text>(_day(3)).style!.color, GlassColors.white);
  }, variant: ios);

  testWidgets('Material path: sorted deletable chips and an add button', (
    t,
  ) async {
    shaderEnv();
    final log = <Set<DateTime>>[];
    await t.pumpWidget(
      appHost(
        _Host(initial: {DateTime(2026, 9, 20), DateTime(2026, 9, 3)}, log: log),
      ),
    );
    expect(find.byType(GlassCalendar), findsNothing);
    final chips = t.widgetList<InputChip>(find.byType(InputChip)).toList();
    expect(chips, hasLength(2));
    // In date order, whatever order the set gave them.
    expect(
      [for (final c in chips) (c.label as Text).data],
      [_label(DateTime(2026, 9, 3)), _label(DateTime(2026, 9, 20))],
    );
    expect(find.byIcon(Icons.add), findsOneWidget);
    chips.first.onDeleted!();
    await t.pump();
    expect(log.last, {DateTime(2026, 9, 20)});
    expect(find.byType(InputChip), findsOneWidget);
  }, variant: android);

  testWidgets('Material path: the add button opens the date picker', (t) async {
    shaderEnv();
    await t.pumpWidget(appHost(const _Host(initial: {}, log: [])));
    expect(find.byType(InputChip), findsNothing);
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  }, variant: android);
}
