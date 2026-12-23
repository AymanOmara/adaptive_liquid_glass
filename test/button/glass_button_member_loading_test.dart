import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));

  testWidgets('a loading control group member spins and can be tapped', (
    t,
  ) async {
    var cancelled = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: GlassControlGroup(
              children: [
                GlassButton.icon(
                  onPressed: () {},
                  icon: CupertinoIcons.play,
                  semanticLabel: 'Play',
                  loading: true,
                  onLoadingPressed: () => cancelled++,
                ),
                GlassButton.icon(
                  onPressed: () {},
                  icon: CupertinoIcons.stop,
                  semanticLabel: 'Stop',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
    await t.tap(find.bySemanticsLabel(RegExp('Play')));
    expect(cancelled, 1);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
