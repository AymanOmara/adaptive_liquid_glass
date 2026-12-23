import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a selection beyond the old list does not report', (t) async {
    shaderEnv();
    final reported = <int>[];
    var count = 3;
    var selected = 1;
    late StateSetter update;
    await t.pumpWidget(
      appHost(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return GlassWheelPicker<int>(
              items: [
                for (var i = 1; i <= count; i++)
                  GlassPickerItem(value: i, label: 'row $i'),
              ],
              selected: selected,
              onChanged: (v) {
                reported.add(v);
                setState(() => selected = v);
              },
            );
          },
        ),
      ),
    );
    update(() {
      count = 10;
      selected = 8;
    });
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(reported, isEmpty);
    expect(selected, 8);
    final wheel = t.widget<ListWheelScrollView>(
      find.byType(ListWheelScrollView),
    );
    expect((wheel.controller! as FixedExtentScrollController).selectedItem, 7);
  }, variant: ios);
}
