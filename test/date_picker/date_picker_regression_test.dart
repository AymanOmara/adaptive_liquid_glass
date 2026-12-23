import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/rendering.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

class _Value<T> extends StatefulWidget {
  const _Value({super.key, required this.initial, required this.builder});

  final T initial;
  final Widget Function(T value, ValueChanged<T> set) builder;

  @override
  State<_Value<T>> createState() => _ValueState<T>();
}

class _ValueState<T> extends State<_Value<T>> {
  late T value = widget.initial;

  void set(T v) => setState(() => value = v);

  @override
  Widget build(BuildContext context) => widget.builder(value, set);
}

final _key = GlobalKey<_ValueState<DateTime>>();

Widget _picker(
  DateTime initial,
  Widget Function(DateTime value, ValueChanged<DateTime> set) builder,
) => _Value<DateTime>(key: _key, initial: initial, builder: builder);

Widget _localised(Locale locale, Widget child) => MaterialApp(
  locale: locale,
  supportedLocales: [locale],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: Scaffold(body: Center(child: child)),
);

Future<void> _increase(WidgetTester t, String value) async {
  t.semantics.performAction(
    find.semantics.byValue(value),
    SemanticsAction.increase,
  );
  await t.pumpAndSettle();
}

Widget _calendar(DateTime selected) => GlassCalendar(
  selected: selected,
  firstDate: DateTime(2026, 9, 10),
  lastDate: DateTime(2026, 11, 20),
  onSelected: (_) {},
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('date wheel stays within firstDate and lastDate', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        _picker(
          DateTime(2026, 6, 20),
          (value, set) => GlassDateWheel(
            value: value,
            firstDate: DateTime(2026, 6, 10),
            lastDate: DateTime(2026, 6, 20),
            onChanged: set,
          ),
        ),
      ),
    );
    await _increase(t, 'June'); // July 20 is past lastDate.
    expect(_key.currentState!.value, DateTime(2026, 6, 20));
    // The wheel returns to the bound.
    expect(find.semantics.byValue('June'), findsOne);
  }, variant: ios);

  testWidgets('a new hour takes the minute the wheel shows', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        _picker(
          DateTime(2026, 10, 6, 10, 7),
          (value, set) => GlassDateWheel(
            value: value,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
            pickerMode: GlassDatePickerMode.time,
            minuteInterval: 15,
            use24HourFormat: true,
            onChanged: set,
          ),
        ),
      ),
    );
    await _increase(t, '10');
    expect(_key.currentState!.value, DateTime(2026, 10, 6, 11));
  }, variant: ios);

  testWidgets('the calendar follows a new selected month', (t) async {
    shaderEnv();
    await t.pumpWidget(appHost(_calendar(DateTime(2026, 10, 6))));
    await t.pumpWidget(appHost(_calendar(DateTime(2026, 11, 3))));
    expect(find.text('November 2026'), findsOneWidget);
  }, variant: ios);

  testWidgets('the calendar does not page past its bounds', (t) async {
    shaderEnv();
    await t.pumpWidget(appHost(_calendar(DateTime(2026, 10, 6))));
    for (var i = 0; i < 3; i++) {
      await t.tap(find.bySemanticsLabel('Next month'), warnIfMissed: false);
      await t.pump();
    }
    expect(find.text('November 2026'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await t.tap(find.bySemanticsLabel('Previous month'), warnIfMissed: false);
      await t.pump();
    }
    expect(find.text('September 2026'), findsOneWidget);
  }, variant: ios);

  testWidgets('French weekday headers are weekday names', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _localised(const Locale('fr'), _calendar(DateTime(2026, 10, 6))),
    );
    expect(find.text('DIM.'), findsOneWidget);
    expect(find.text('LUN.'), findsOneWidget);
  }, variant: ios);

  testWidgets('Persian days read in Persian digits', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _localised(const Locale('fa'), _calendar(DateTime(2026, 10, 6))),
    );
    expect(find.text('۲۰'), findsOneWidget);
    expect(find.text('20'), findsNothing);
  }, variant: ios);

  testWidgets('Material calendar follows a new value', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        _picker(
          DateTime(2026, 10, 6),
          (value, set) => GlassDatePicker(
            value: value,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
            style: GlassDatePickerStyle.graphical,
            onChanged: set,
          ),
        ),
      ),
    );
    // A day picked in the calendar keeps the calendar.
    final state = t.state(find.byType(CalendarDatePicker));
    await t.tap(find.text('20'));
    await t.pumpAndSettle();
    expect(t.state(find.byType(CalendarDatePicker)), same(state));
    _key.currentState!.set(DateTime(2027, 3, 5));
    await t.pumpAndSettle();
    expect(find.text('March 2027'), findsOneWidget);
  }, variant: android);

  testWidgets('Material: adding a day looks back when later ones are taken', (
    t,
  ) async {
    shaderEnv();
    final today = DateUtils.dateOnly(DateTime.now());
    await t.pumpWidget(
      appHost(
        GlassMultiDatePicker(
          value: {today},
          firstDate: DateUtils.addDaysToDate(today, -10),
          lastDate: today,
          onChanged: (_) {},
        ),
      ),
    );
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
  }, variant: android);

  testWidgets('the time picker honours useRootNavigator', (t) async {
    shaderEnv();
    final nested = GlobalKey<NavigatorState>();
    late BuildContext inner;
    await t.pumpWidget(
      appHost(
        Navigator(
          key: nested,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) {
              inner = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    showGlassTimePicker(
      context: inner,
      initialTime: const GlassTimeOfDay(hour: 9, minute: 0),
    );
    await t.pumpAndSettle();
    expect(find.byType(GlassDateWheel), findsOneWidget);
    expect(nested.currentState!.canPop(), isFalse);
  }, variant: ios);
}
