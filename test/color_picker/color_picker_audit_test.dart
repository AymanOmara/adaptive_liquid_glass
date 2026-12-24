import 'package:adaptive_liquid_glass/src/color_picker/color_picker_metrics.dart';
import 'package:adaptive_liquid_glass/src/color_picker/color_value_field.dart';
import 'package:adaptive_liquid_glass/src/color_picker/glass_color_picker_panel.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Future<List<Color>> _sliders(WidgetTester t, Color value) async {
  t.view.physicalSize = const Size(402, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  shaderEnv();
  final picked = <Color>[];
  await t.pumpWidget(
    appHost(
      GlassColorPickerPanel(
        value: value,
        savedColors: const [],
        onChanged: picked.add,
      ),
    ),
  );
  await t.tap(find.text('Sliders'));
  await t.pumpAndSettle();
  return picked;
}

Finder _fields(double width) => find.descendant(
  of: find.byWidgetPredicate((w) => w is ColorValueField && w.width == width),
  matching: find.byType(EditableText),
);

Finder get _hex => _fields(ColorPickerMetrics.hexFieldWidth);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('value fields take Arabic-Indic and Persian digits', (t) async {
    final picked = await _sliders(t, const Color(0xFF000000));
    final numbers = _fields(ColorPickerMetrics.fieldWidth);
    await t.enterText(numbers.first, '٢٥٥');
    expect(picked.last, const Color(0xFFFF0000));
    await t.enterText(numbers.at(1), '۱۲۸');
    expect(picked.last, const Color(0xFFFF8000));
    await t.enterText(numbers.last, '٥٠%');
    expect(picked.last.a, closeTo(0.5, 0.01));
    await t.enterText(_hex, '٠٠FF٠٠');
    expect(picked.last.g, 1);
  }, variant: ios);

  testWidgets('a six-digit hex code keeps the opacity', (t) async {
    final picked = await _sliders(t, const Color(0x80FF0000));
    await t.enterText(_hex, '00FF00');
    expect(picked.last, const Color(0x8000FF00));
  }, variant: ios);
}
