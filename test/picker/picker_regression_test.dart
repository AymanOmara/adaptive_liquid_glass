import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  const items = [
    GlassPickerItem<String?>(value: null, label: 'None'),
    GlassPickerItem<String?>(value: 'a', label: 'Apple'),
  ];

  testWidgets('a navigation link reports a null choice', (t) async {
    shaderEnv();
    final picked = <String?>[];
    await t.pumpWidget(
      appHost(
        GlassPicker<String?>(
          style: GlassPickerStyle.navigationLink,
          label: const Text('Fruit'),
          items: items,
          selected: 'a',
          onChanged: picked.add,
        ),
      ),
    );
    await t.tap(find.text('Fruit'));
    await t.pumpAndSettle();
    await t.tap(find.text('None'));
    await t.pumpAndSettle();
    expect(picked, [null]);
  }, variant: ios);

  testWidgets('Material: a choice that is not listed shows none', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassPicker<String>(
          items: const [GlassPickerItem(value: 'a', label: 'Apple')],
          selected: 'gone',
          onChanged: (_) {},
        ),
      ),
    );
    expect(t.takeException(), isNull);
  }, variant: android);
}
