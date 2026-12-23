import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

void _screen(WidgetTester t, Size size) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.reset);
}

/// A home page with a page over it, whose context the dialogs open from.
Future<BuildContext> _page(
  WidgetTester t, {
  ValueNotifier<double>? scale,
}) async {
  final navigator = GlobalKey<NavigatorState>();
  late BuildContext page;
  await t.pumpWidget(
    MaterialApp(
      navigatorKey: navigator,
      builder: scale == null
          ? null
          : (context, child) => ValueListenableBuilder<double>(
              valueListenable: scale,
              builder: (context, value, _) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(value)),
                child: child!,
              ),
            ),
      home: const Text('Home'),
    ),
  );
  navigator.currentState!.push(
    MaterialPageRoute<void>(
      builder: (context) {
        page = context;
        return const Scaffold(body: Text('Page'));
      },
    ),
  );
  await t.pumpAndSettle();
  return page;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('submitting twice closes only the alert', (t) async {
    shaderEnv();
    final page = await _page(t);
    String? typed;
    showGlassTextPrompt(
      context: page,
      title: 'Rename',
      initialValue: 'List',
    ).then((v) => typed = v);
    await t.pumpAndSettle();
    final submit = t.widget<EditableText>(find.byType(EditableText));
    submit.onSubmitted!('List');
    submit.onSubmitted!('List');
    await t.pumpAndSettle();
    expect(typed, 'List');
    expect(find.text('Page'), findsOneWidget);
  }, variant: ios);

  testWidgets('more actions than fit scroll', (t) async {
    shaderEnv();
    _screen(t, const Size(844, 390));
    final page = await _page(t);
    String? chosen;
    showGlassActionSheet(
      context: page,
      title: 'Move to',
      actions: [
        for (var i = 0; i < 10; i++) GlassDialogAction(label: 'Folder $i'),
      ],
    ).then((a) => chosen = a?.label);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('Folder 9'));
    await t.pumpAndSettle();
    await t.tap(find.text('Folder 9'));
    await t.pumpAndSettle();
    expect(chosen, 'Folder 9');
  }, variant: ios);

  testWidgets('a text alert fits above the keyboard in landscape', (t) async {
    shaderEnv();
    _screen(t, const Size(844, 390));
    final page = await _page(t);
    showGlassTextInputAlert(
      context: page,
      title: 'Your own',
      fields: const [GlassAlertTextField(), GlassAlertTextField()],
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).first, 'abc');
    await t.enterText(find.byType(EditableText).last, 'def');
    t.view.viewInsets = const FakeViewPadding(bottom: 220);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    // What was typed survives the keyboard arriving.
    expect(find.text('abc'), findsOneWidget);
    await t.ensureVisible(find.text('OK'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.byType(EditableText), findsNothing);
  }, variant: ios);

  testWidgets('a text size change keeps what was typed', (t) async {
    shaderEnv();
    final scale = ValueNotifier<double>(1);
    addTearDown(scale.dispose);
    final page = await _page(t, scale: scale);
    showGlassTextPrompt(context: page, title: 'Rename');
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText), 'abc');
    scale.value = 1.5;
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('abc'), findsOneWidget);
  }, variant: ios);
}
