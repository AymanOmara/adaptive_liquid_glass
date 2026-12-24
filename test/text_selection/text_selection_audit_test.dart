import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('the Live Text glyph has a screen-reader label', (t) async {
    final handle = t.ensureSemantics();
    shaderEnv();
    await t.pumpWidget(
      appHost(
        GlassTextSelectionToolbar(
          anchors: const TextSelectionToolbarAnchors(
            primaryAnchor: Offset(200, 200),
          ),
          buttonItems: [
            ContextMenuButtonItem(
              type: ContextMenuButtonType.liveTextInput,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Scan text'), findsOne);
    handle.dispose();
  }, variant: ios);
}
