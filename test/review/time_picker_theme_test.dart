import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../native/native_glass_layer_test.dart' show iosEnv, mockNative;

void main() {
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  // With useRootNavigator (the default) the sheet is shown from the root
  // navigator's own context, so the themes around the caller are not
  // captured, as they are for every other sheet and were in 0.10.1.
  testWidgets('the time picker keeps the caller\'s glass theme', (t) async {
    iosEnv();
    mockNative(t);
    late BuildContext page;
    await t.pumpWidget(
      CupertinoApp(
        home: LiquidGlassTheme(
          data: const LiquidGlassThemeData(defaultMode: GlassRenderMode.shader),
          child: Builder(
            builder: (context) {
              page = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    );
    showGlassTimePicker(
      context: page,
      initialTime: const GlassTimeOfDay(hour: 9, minute: 30),
    );
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    final wheel = t.element(find.byType(GlassDateWheel));
    expect(LiquidGlassTheme.of(wheel).defaultMode, GlassRenderMode.shader);
  }, variant: ios);
}
