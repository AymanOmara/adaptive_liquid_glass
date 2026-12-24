import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

bool _fieldFocused(WidgetTester t) =>
    t.widget<EditableText>(find.byType(EditableText).last).focusNode.hasFocus;

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('activate() focuses the field', (t) async {
    shaderEnv();
    final controller = GlassSearchController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        GlassSearchable(controller: controller, child: const SizedBox.expand()),
      ),
    );
    controller.activate();
    await t.pumpAndSettle();
    expect(_fieldFocused(t), isTrue);
    expect(t.testTextInput.isVisible, isTrue);
  }, variant: ios);

  testWidgets('a controller that starts active focuses the field', (t) async {
    shaderEnv();
    final controller = GlassSearchController(isActive: true);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        GlassSearchable(controller: controller, child: const SizedBox.expand()),
      ),
    );
    await t.pumpAndSettle();
    expect(_fieldFocused(t), isTrue);
  }, variant: ios);

  testWidgets('Material: activate() opens the focused search view', (t) async {
    shaderEnv();
    final controller = GlassSearchController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      _app(
        GlassSearchable(controller: controller, child: const SizedBox.expand()),
      ),
    );
    controller.activate();
    await t.pumpAndSettle();
    expect(controller.textController.isOpen, isTrue);
    expect(t.testTextInput.isVisible, isTrue);
    controller.cancel();
    await t.pumpAndSettle();
    expect(controller.textController.isOpen, isFalse);
  }, variant: android);

  testWidgets('the field keeps focus across a switch to Material and back', (
    t,
  ) async {
    shaderEnv();
    final mode = ValueNotifier<GlassRenderMode?>(null);
    addTearDown(mode.dispose);
    await t.pumpWidget(
      _app(
        ValueListenableBuilder(
          valueListenable: mode,
          builder: (_, m, _) => Center(child: GlassSearchField(mode: m)),
        ),
      ),
    );
    await t.tap(find.byType(CupertinoTextField));
    await t.pumpAndSettle();
    mode.value = GlassRenderMode.material;
    await t.pumpAndSettle();
    expect(_fieldFocused(t), isTrue);
    mode.value = null;
    await t.pumpAndSettle();
    expect(_fieldFocused(t), isTrue);
  }, variant: ios);
}
