// Wirdi gap 1: an alert with text fields whose confirm button waits for
// valid input, plus disabled dialog actions in general.
import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Future<void> _open(
  WidgetTester t,
  Future<void> Function(BuildContext) open,
) async {
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => open(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

Finder get _fields => find.byType(EditableText);

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  for (final (name, variant) in [('glass', ios), ('Material', android)]) {
    group(name, () {
      testWidgets('Save waits for text, then returns it', (t) async {
        shaderEnv();
        String? result = 'unset';
        await _open(t, (context) async {
          result = await showGlassTextPrompt(
            context: context,
            title: 'Rename',
            placeholder: 'Name',
            confirmLabel: 'Save',
          );
        });
        expect(find.text('Rename'), findsOneWidget);
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(find.text('Rename'), findsOneWidget, reason: 'still open');

        await t.enterText(_fields, 'Morning');
        await t.pumpAndSettle();
        await t.tap(find.text('Save'));
        await t.pumpAndSettle();
        expect(find.text('Rename'), findsNothing);
        expect(result, 'Morning');
      }, variant: variant);

      testWidgets('Cancel returns null', (t) async {
        shaderEnv();
        String? result = 'unset';
        await _open(t, (context) async {
          result = await showGlassTextPrompt(
            context: context,
            title: 'Rename',
            initialValue: 'Evening',
          );
        });
        await t.tap(find.text('Cancel'));
        await t.pumpAndSettle();
        expect(result, isNull);
      }, variant: variant);

      testWidgets('initial value, max length and number keyboard', (t) async {
        shaderEnv();
        await _open(t, (context) async {
          await showGlassTextPrompt(
            context: context,
            title: 'Count',
            initialValue: '33',
            keyboardType: TextInputType.number,
            maxLength: 3,
          );
        });
        final field = t.widget<EditableText>(_fields);
        expect(field.controller.text, '33');
        expect(field.keyboardType, TextInputType.number);
        await t.enterText(_fields, '123456');
        await t.pump();
        expect(t.widget<EditableText>(_fields).controller.text, '123');
      }, variant: variant);

      testWidgets('several fields, a validator, Done confirms', (t) async {
        shaderEnv();
        List<String>? result;
        await _open(t, (context) async {
          result = await showGlassTextInputAlert(
            context: context,
            title: 'Your own zikr',
            fields: const [
              GlassAlertTextField(placeholder: 'Words'),
              GlassAlertTextField(
                placeholder: 'Repeat',
                keyboardType: TextInputType.number,
              ),
            ],
            confirmLabel: 'Add',
            canConfirm: (v) =>
                v[0].trim().isNotEmpty && int.tryParse(v[1]) != null,
          );
        });
        expect(_fields, findsNWidgets(2));
        await t.enterText(_fields.at(0), 'Subhan Allah');
        await t.enterText(_fields.at(1), 'x');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        expect(find.text('Your own zikr'), findsOneWidget, reason: 'invalid');

        await t.enterText(_fields.at(1), '33');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        expect(find.text('Your own zikr'), findsNothing);
        expect(result, ['Subhan Allah', '33']);
      }, variant: variant);
    });
  }

  testWidgets('a disabled action greys out and ignores taps (glass)', (
    t,
  ) async {
    shaderEnv();
    final ready = ValueNotifier(false);
    addTearDown(ready.dispose);
    GlassDialogAction? chosen;
    await _open(t, (context) async {
      chosen = await showGlassAlert(
        context: context,
        title: 'Only after',
        actions: [GlassDialogAction(label: 'Done', enabled: ready)],
      );
    });
    expect(
      t.getSemantics(find.text('Done')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(find.text('Only after'), findsOneWidget);
    ready.value = true;
    await t.pump();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(chosen?.label, 'Done');
  }, variant: ios);

  testWidgets('a disabled action is a disabled TextButton (Material)', (
    t,
  ) async {
    shaderEnv();
    final ready = ValueNotifier(false);
    addTearDown(ready.dispose);
    await _open(t, (context) async {
      await showGlassAlert(
        context: context,
        title: 'Only after',
        actions: [GlassDialogAction(label: 'Done', enabled: ready)],
      );
    });
    TextButton button() => t.widget<TextButton>(
      find.ancestor(of: find.text('Done'), matching: find.byType(TextButton)),
    );
    expect(button().onPressed, isNull);
    ready.value = true;
    await t.pump();
    expect(button().onPressed, isNotNull);
  }, variant: android);
}
