import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/refresh/refresh_metrics.dart';
import 'package:adaptive_liquid_glass/src/refresh/refresh_spinner.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

RefreshSpinner _spinner(WidgetTester t) =>
    t.widget(find.byType(RefreshSpinner));

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('pulling reveals the spinner spokes with the progress', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(const GlassRefreshIndicator(progress: 0.4, refreshing: false)),
    );
    expect(_spinner(t).progress, 0.4);
    expect(_spinner(t).refreshing, isFalse);
  }, variant: ios);

  testWidgets('refreshing spins the fully revealed spinner', (t) async {
    shaderEnv();
    await t.pumpWidget(
      plainHost(const GlassRefreshIndicator(progress: 0.4, refreshing: true)),
    );
    expect(_spinner(t).refreshing, isTrue);
    expect(t.binding.hasScheduledFrame, isTrue);
  }, variant: ios);

  testWidgets("the spokes are UIKit's measured grey, light and dark", (
    t,
  ) async {
    shaderEnv();
    Future<int> spokes(Brightness brightness) async {
      await t.pumpWidget(
        plainHost(
          CupertinoTheme(
            data: CupertinoThemeData(brightness: brightness),
            child: const GlassRefreshIndicator(progress: 1, refreshing: true),
          ),
        ),
      );
      return _spinner(t).color.toARGB32();
    }

    // iOS 26.4, `-controls refreshmotion` / `refreshmotiondark`.
    expect(await spokes(Brightness.light), 0xFF6E6E6E);
    expect(await spokes(Brightness.dark), 0xFF888893);
  }, variant: ios);

  test("the pull darkens the spokes one by one, as UIKit's", () {
    // A slow pull of SwiftUI's .refreshable (iOS 26.4), 123 of 189 pt:
    // three spokes at 0.57, 0.35 and 0.11 of a black at 0.953.
    double spoke(int i) => RefreshMetrics.spokeReveal(i, 123 / 189) * 0.953;
    expect(spoke(0), closeTo(0.57, 0.01));
    expect(spoke(1), closeTo(0.35, 0.01));
    expect(spoke(2), closeTo(0.11, 0.01));
    expect(spoke(3), 0);
    for (var i = 0; i < RefreshMetrics.spokeCount; i++) {
      expect(RefreshMetrics.spokeReveal(i, 0), 0);
      expect(RefreshMetrics.spokeReveal(i, 1), greaterThan(0.8));
    }
  });

  testWidgets('after the refresh the spinner shrinks away', (t) async {
    shaderEnv();
    Future<void> show(double progress, {bool refreshing = false}) =>
        t.pumpWidget(
          plainHost(
            GlassRefreshIndicator(progress: progress, refreshing: refreshing),
          ),
        );
    final scale = find.descendant(
      of: find.byType(RefreshSpinner),
      matching: find.byType(Transform),
    );
    await show(1, refreshing: true);
    expect(scale, findsNothing);
    await show(0.5);
    expect(t.widget<Transform>(scale).transform.storage[0], 0.5);
    // Pulled again: the spokes' reveal, at full size.
    await show(0.6);
    expect(scale, findsNothing);
    await show(0);
    await t.pumpAndSettle();
  }, variant: ios);
}
