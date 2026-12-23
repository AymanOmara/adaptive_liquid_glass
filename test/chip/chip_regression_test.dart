import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('Material: a selected tag shows selected', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(const GlassChip(label: 'Whales', selected: true)),
    );
    expect(t.widget<InputChip>(find.byType(InputChip)).selected, isTrue);
  }, variant: android);
}
