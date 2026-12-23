import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('the next-page chevron has a name', (t) async {
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassTextSelectionToolbar(
          anchors: const TextSelectionToolbarAnchors(
            primaryAnchor: Offset(200, 200),
          ),
          buttonItems: [
            for (var i = 0; i < 12; i++)
              ContextMenuButtonItem(label: 'Action $i', onPressed: () {}),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Next page'), findsOneWidget);
  }, variant: ios);
}
