import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  Future<double> plus(
    WidgetTester t, {
    required double value,
    required double max,
    required double step,
  }) async {
    shaderEnv();
    var current = value;
    await t.pumpWidget(
      plainHost(
        StatefulBuilder(
          builder: (context, setState) => GlassStepper(
            value: current,
            max: max,
            step: step,
            onChanged: (v) => setState(() => current = v),
          ),
        ),
      ),
    );
    await t.tap(find.byIcon(CupertinoIcons.plus));
    await t.pump();
    return current;
  }

  testWidgets('a decimal step reaches the maximum', (t) async {
    expect(await plus(t, value: 0.2, max: 0.3, step: 0.1), 0.3);
  }, variant: ios);

  testWidgets('a last, shorter step reaches the maximum', (t) async {
    expect(await plus(t, value: 9, max: 10, step: 3), 10);
  }, variant: ios);
}
