import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoApp;
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../api/hosts.dart';

Future<BuildContext> _context(WidgetTester t) async {
  late BuildContext found;
  final body = Builder(
    builder: (context) {
      found = context;
      return const SizedBox.expand();
    },
  );
  await t.pumpWidget(MaterialApp(home: Scaffold(body: body)));
  return found;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a Material toast with an action still auto-dismisses', (
    t,
  ) async {
    shaderEnv();
    final context = await _context(t);
    showGlassToast(
      context,
      message: 'Deleted',
      action: GlassToastAction(label: 'Undo', onPressed: () {}),
    );
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Deleted'), findsNothing);
  }, variant: android);

  testWidgets('a Material app without a Scaffold gets the overlay toast', (
    t,
  ) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const SizedBox()),
    );
    showGlassToast(navigator.currentContext!, message: 'Saved');
    await t.pump();
    expect(t.takeException(), isNull);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Saved'), findsOneWidget);
    await t.pumpAndSettle();
    // The timer schedules no frames: wait it out.
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  }, variant: android);

  testWidgets("from the navigator's context it finds the page's Scaffold", (
    t,
  ) async {
    shaderEnv();
    final navigator = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Scaffold()),
    );
    showGlassToast(navigator.currentContext!, message: 'Saved');
    await t.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 1));
  }, variant: android);

  testWidgets('a waiting Material toast can be dismissed', (t) async {
    shaderEnv();
    final context = await _context(t);
    showGlassToast(context, message: 'First');
    final second = showGlassToast(context, message: 'Second');
    var closed = false;
    second.closed.then((_) => closed = true);
    await t.pumpAndSettle();
    second.dismiss();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('First'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
    expect(closed, isTrue);
  }, variant: android);

  testWidgets('replace completes the waiting Material toasts', (t) async {
    shaderEnv();
    final context = await _context(t);
    showGlassToast(context, message: 'First');
    final second = showGlassToast(context, message: 'Second');
    var closed = false;
    second.closed.then((_) => closed = true);
    await t.pumpAndSettle();
    showGlassToast(context, message: 'Third', replace: true);
    await t.pumpAndSettle();
    expect(closed, isTrue);
    second.dismiss();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Third'), findsOneWidget);
  }, variant: android);

  testWidgets('a double tap on the action runs it once', (t) async {
    shaderEnv();
    final context = await _context(t);
    var undone = 0;
    showGlassToast(
      context,
      message: 'Deleted',
      action: GlassToastAction(label: 'Undo', onPressed: () => undone++),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Undo'));
    await t.pump(const Duration(milliseconds: 20));
    await t.tap(find.text('Undo'), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(undone, 1);
  }, variant: ios);

  testWidgets('a Material overlay toast sits above the keyboard', (t) async {
    shaderEnv();
    t.view.viewInsets = const FakeViewPadding(bottom: 900);
    addTearDown(t.view.reset);
    late BuildContext context;
    // No ScaffoldMessenger: the toast draws itself in the overlay.
    await t.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    showGlassToast(context, message: 'Saved');
    await t.pumpAndSettle();
    // 600 tall, a 300-pt keyboard.
    expect(t.getRect(find.text('Saved')).bottom, lessThan(300));
  }, variant: android);

  testWidgets('assistive tech can dismiss a toast', (t) async {
    shaderEnv();
    final semantics = t.ensureSemantics();
    final context = await _context(t);
    final toast = showGlassToast(context, message: 'Offline', duration: null);
    var closed = false;
    toast.closed.then((_) => closed = true);
    await t.pumpAndSettle();
    final node = t.getSemantics(find.text('Offline'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.dismiss), isTrue);
    node.owner!.performAction(node.id, SemanticsAction.dismiss);
    await t.pumpAndSettle();
    expect(closed, isTrue);
    semantics.dispose();
  }, variant: ios);

  testWidgets('closed completes when the app goes away', (t) async {
    shaderEnv();
    final context = await _context(t);
    final first = showGlassToast(context, message: 'One', duration: null);
    final second = showGlassToast(context, message: 'Two');
    var closed = 0;
    first.closed.then((_) => closed++);
    second.closed.then((_) => closed++);
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await t.pumpAndSettle();
    expect(closed, 2);
  }, variant: ios);
}
