import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a field in the title keeps focus across a switch to Material '
      'and back', (t) async {
    shaderEnv();
    final node = FocusNode();
    addTearDown(node.dispose);
    final mode = ValueNotifier<GlassRenderMode?>(null);
    addTearDown(mode.dispose);
    await t.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: mode,
          builder: (_, m, _) => GlassScaffold(
            body: const SizedBox.expand(),
            navigationBar: GlassNavigationBar(
              mode: m,
              title: SizedBox(
                width: 200,
                child: CupertinoTextField(focusNode: node),
              ),
            ),
          ),
        ),
      ),
    );
    node.requestFocus();
    await t.pumpAndSettle();
    mode.value = GlassRenderMode.material;
    await t.pumpAndSettle();
    expect(node.hasFocus, isTrue);
    expect(t.testTextInput.isVisible, isTrue);
    mode.value = null;
    await t.pumpAndSettle();
    expect(node.hasFocus, isTrue);
  }, variant: ios);
}
