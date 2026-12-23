import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_constants.dart';
import 'package:adaptive_liquid_glass/src/core/glass_variant_constants.dart';
import 'package:adaptive_liquid_glass/src/group/glass_group_scope.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

double _lut(double v, List<double> knots) {
  final x = v.clamp(0.0, 1.0) * 8;
  final i = x.floor().clamp(0, 7);
  return knots[i] + (knots[i + 1] - knots[i]) * (x - i);
}

/// The shader's tone stages (liquid_glass.frag) for a flat grey page under
/// a shape of [halfSide], 0-255.
double flatLevel(GlassVariantConstants v, double page, {double halfSide = 22}) {
  var c = _lut(page, v.toneKnots);
  if (v.toneLiftSizeRef > 0) {
    final size = (1 - halfSide / v.toneLiftSizeRef).clamp(0.0, 1.0);
    final dark = (1 - c / v.toneLiftKnee).clamp(0.0, double.infinity);
    c += v.toneLift * size * dark * dark;
  }
  final pre = c;
  c += (v.fillColor.g - c) * v.fillOpacity;
  c *= 1 - v.dim;
  c += v.ambientLift * (page - 0.2).clamp(0.0, 1.0) * (1 - 0.6 * pre);
  if (halfSide <= v.smallSizeLo) c = _lut(c, v.smallToneKnots);
  return c.clamp(0.0, 1.0) * 255;
}

GlassConstants _constantsAt(WidgetTester t, Finder f) => t
    .widget<GlassGroupScope>(
      find.ancestor(of: f, matching: find.byType(GlassGroupScope)).first,
    )
    .constants;

Widget _page({List<Widget> actions = const [], Widget? body}) => MaterialApp(
  home: Scaffold(
    appBar: GlassNavigationBar(title: const Text('Inbox'), actions: actions),
    body: body,
  ),
);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  final more = GlassButton.icon(
    onPressed: () {},
    icon: CupertinoIcons.ellipsis,
    semanticLabel: 'More',
  );

  testWidgets('bar items over flat pages match SwiftUI', (t) async {
    shaderEnv();
    await t.pumpWidget(_page(actions: [more]));
    final c = _constantsAt(t, find.byIcon(CupertinoIcons.ellipsis));
    // A stock bar's glass on iOS 26.4 (page grey 0-1 -> level 0-255).
    final dark = {0.0: 19, 0.125: 28, 0.25: 42, 0.375: 70, 0.5: 89, 0.75: 103};
    final light = {
      0.25: 174,
      0.375: 188,
      0.5: 205,
      0.75: 236,
      0.875: 246,
      1.0: 253,
    };
    for (final MapEntry(:key, :value) in dark.entries) {
      expect(flatLevel(c.regularDark, key), closeTo(value, 4), reason: '$key');
    }
    for (final MapEntry(:key, :value) in light.entries) {
      expect(flatLevel(c.regular, key), closeTo(value, 8), reason: '$key');
    }
    expect(flatLevel(c.regular, 1), closeTo(253, 2));
  }, variant: ios);

  testWidgets('glass outside the bar and a menu it opens keep their own', (
    t,
  ) async {
    shaderEnv();
    await t.pumpWidget(
      _page(
        actions: [
          GlassMenuButton(
            items: [GlassMenuItem(label: 'Archive', onSelected: () {})],
          ),
        ],
        body: Center(
          child: GlassButton(onPressed: () {}, child: const Text('Body')),
        ),
      ),
    );
    const standard = GlassConstants.standard;
    expect(_constantsAt(t, find.text('Body')), standard);
    expect(
      _constantsAt(t, find.byIcon(CupertinoIcons.ellipsis)),
      isNot(standard),
    );
    await t.tap(find.byIcon(CupertinoIcons.ellipsis));
    await t.pumpAndSettle();
    expect(_constantsAt(t, find.text('Archive')), standard);
  }, variant: ios);

  testWidgets("an app's own regular glass wins in the bar", (t) async {
    shaderEnv();
    final own = GlassConstants.fromJson(const {
      'regular': {'fillOpacity': 0.3},
    });
    await t.pumpWidget(
      LiquidGlassTheme(
        data: LiquidGlassThemeData(constants: own),
        child: _page(actions: [more]),
      ),
    );
    final c = _constantsAt(t, find.byIcon(CupertinoIcons.ellipsis));
    expect(c.regular, own.regular);
    expect(c.regularDark, isNot(own.regularDark));
  }, variant: ios);
}
