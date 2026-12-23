import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

/// Opens a dialog from a page over the home page.
Future<void> _pumpPage(WidgetTester t, void Function(BuildContext) open) async {
  final navigator = GlobalKey<NavigatorState>();
  await t.pumpWidget(
    MaterialApp(navigatorKey: navigator, home: const Text('Home')),
  );
  navigator.currentState!.push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => open(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a confirmation dialog with only Cancel draws it', (t) async {
    shaderEnv();
    await _pumpPage(
      t,
      (context) => showGlassConfirmationDialog(
        context: context,
        title: 'Nothing to do',
        actions: const [
          GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
        ],
      ),
    );
    expect(find.text('Cancel'), findsOneWidget);
  }, variant: ios);

  testWidgets('tall alert content scrolls on a small window', (t) async {
    shaderEnv();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(600, 360);
    addTearDown(t.view.reset);
    await _pumpPage(
      t,
      (context) => showGlassAlert(
        context: context,
        title: 'Pick',
        content: const SizedBox(height: 320),
      ),
    );
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.text('OK'));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(find.text('Pick'), findsNothing);
  }, variant: ios);

  testWidgets('an alert names its route for screen readers', (t) async {
    shaderEnv();
    final semantics = t.ensureSemantics();
    await _pumpPage(
      t,
      (context) => showGlassAlert(context: context, title: 'Sure?'),
    );
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.flagsCollection.namesRoute &&
            node.flagsCollection.scopesRoute &&
            node.label == 'Alert',
      ),
      findsOne,
    );
    semantics.dispose();
  }, variant: ios);
}
