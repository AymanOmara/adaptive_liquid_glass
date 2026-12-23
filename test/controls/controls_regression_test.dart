import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a tap ends with the tapped value', (t) async {
    shaderEnv();
    var value = 0.0;
    final calls = <String>[];
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) => GlassSlider(
            value: value,
            onChangeStart: (v) => calls.add('start $v'),
            onChanged: (v) {
              calls.add('change ${v.toStringAsFixed(1)}');
              setState(() => value = v);
            },
            onChangeEnd: (v) => calls.add('end ${v.toStringAsFixed(1)}'),
          ),
        ),
      ),
    );
    await t.tap(find.byType(GlassSlider));
    await t.pumpAndSettle();
    expect(calls, ['start 0.0', 'change 0.5', 'end 0.5']);
  }, variant: ios);

  testWidgets('a range tap ends with the tapped range', (t) async {
    shaderEnv();
    var values = const GlassRangeValues(0, 1);
    final ends = <GlassRangeValues>[];
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) => GlassRangeSlider(
            values: values,
            onChanged: (v) => setState(() => values = v),
            onChangeEnd: ends.add,
          ),
        ),
      ),
    );
    final box = t.getRect(find.byType(GlassRangeSlider));
    await t.tapAt(Offset(box.left + box.width * 0.25, box.center.dy));
    await t.pumpAndSettle();
    expect(values.start, greaterThan(0.1));
    expect(ends, [values]);
  }, variant: ios);

  testWidgets('a second finger does not break a range drag', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassRangeSlider(
          values: const GlassRangeValues(0.2, 0.8),
          onChanged: (_) {},
        ),
      ),
    );
    final box = t.getRect(find.byType(GlassRangeSlider));
    final a = await t.startGesture(
      Offset(box.left + box.width * 0.2, box.center.dy),
    );
    final b = await t.startGesture(
      Offset(box.left + box.width * 0.8, box.center.dy),
      pointer: 2,
    );
    await b.up();
    await a.moveBy(const Offset(40, 0));
    await a.moveBy(const Offset(40, 0));
    await a.up();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  }, variant: ios);

  Widget segmented(List<int> picked, {required bool scrolls}) {
    final control = GlassSegmentedControl<int>(
      segments: const [
        GlassSegment(value: 0, label: Text('One')),
        GlassSegment(value: 1, label: Text('Two')),
      ],
      selected: 0,
      onChanged: picked.add,
    );
    return appHost(
      scrolls
          ? ListView(children: [control, const SizedBox(height: 2000)])
          : control,
    );
  }

  testWidgets('a scroll starting on a segment picks nothing', (t) async {
    shaderEnv();
    final picked = <int>[];
    await t.pumpWidget(segmented(picked, scrolls: true));
    await t.drag(find.text('Two'), const Offset(0, -200));
    await t.pumpAndSettle();
    expect(picked, isEmpty);
    // A tap and a drag across still pick.
    await t.drag(find.byType(Scrollable), const Offset(0, 200));
    await t.pumpAndSettle();
    await t.tap(find.text('Two'));
    await t.pumpAndSettle();
    expect(picked, [1]);
    await t.drag(
      find.text('One'),
      Offset(t.getSize(find.byType(ListView)).width / 2, 0),
    );
    await t.pumpAndSettle();
    expect(picked, [1, 1]);
  }, variant: ios);

  testWidgets('a finger that strays up or down still picks', (t) async {
    shaderEnv();
    final picked = <int>[];
    await t.pumpWidget(segmented(picked, scrolls: false));
    await t.drag(find.text('Two'), const Offset(0, 60));
    await t.pumpAndSettle();
    expect(picked, [1]);
  }, variant: ios);
}
