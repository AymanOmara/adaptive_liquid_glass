import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../api/hosts.dart';

/// Answers the clipboard calls with [text] (null: an empty clipboard) and
/// counts the reads.
void mockClipboard(WidgetTester t, String? text, {List<String>? calls}) {
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      calls?.add(call.method);
      return switch (call.method) {
        'Clipboard.hasStrings' => <String, Object?>{
          'value': text != null && text.isNotEmpty,
        },
        'Clipboard.getData' =>
          text == null ? null : <String, Object?>{'text': text},
        _ => null,
      };
    },
  );
  addTearDown(
    () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('a glass capsule with the clipboard glyph and "Paste"', (
    t,
  ) async {
    shaderEnv();
    mockClipboard(t, 'hi');
    await t.pumpWidget(plainHost(GlassPasteButton(onPaste: (_) {})));
    await t.pump();
    expect(find.byIcon(PasteButtonMetrics.icon), findsOneWidget);
    expect(find.text('Paste'), findsOneWidget);
    expect(find.byType(LiquidGlass), findsOneWidget);
  }, variant: ios);

  testWidgets('a tap hands the clipboard text to onPaste', (t) async {
    shaderEnv();
    mockClipboard(t, 'copied words');
    final pasted = <String>[];
    await t.pumpWidget(plainHost(GlassPasteButton(onPaste: pasted.add)));
    await t.pump();
    await t.tap(find.text('Paste'));
    await t.pump();
    expect(pasted, ['copied words']);
  }, variant: ios);

  testWidgets('disabled while the clipboard has no text', (t) async {
    shaderEnv();
    final calls = <String>[];
    mockClipboard(t, null, calls: calls);
    final s = t.ensureSemantics();
    final pasted = <String>[];
    await t.pumpWidget(plainHost(GlassPasteButton(onPaste: pasted.add)));
    await t.pump();
    expect(calls, contains('Clipboard.hasStrings'));
    expect(
      t.getSemantics(find.byIcon(PasteButtonMetrics.icon)),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    await t.tap(find.text('Paste'), warnIfMissed: false);
    await t.pump();
    expect(pasted, isEmpty);
    s.dispose();
  }, variant: ios);

  testWidgets('null onPaste disables the button', (t) async {
    shaderEnv();
    mockClipboard(t, 'hi');
    final s = t.ensureSemantics();
    await t.pumpWidget(plainHost(const GlassPasteButton(onPaste: null)));
    await t.pump();
    expect(
      t.getSemantics(find.byIcon(PasteButtonMetrics.icon)),
      isSemantics(isButton: true, isEnabled: false),
    );
    s.dispose();
  }, variant: ios);

  testWidgets('iconOnly drops the text but keeps "Paste" for assistive tech', (
    t,
  ) async {
    shaderEnv();
    mockClipboard(t, 'hi');
    final s = t.ensureSemantics();
    await t.pumpWidget(
      plainHost(GlassPasteButton(iconOnly: true, onPaste: (_) {})),
    );
    await t.pump();
    expect(find.text('Paste'), findsNothing);
    expect(find.bySemanticsLabel('Paste'), findsOneWidget);
    s.dispose();
  }, variant: ios);

  testWidgets('a custom label replaces "Paste"', (t) async {
    shaderEnv();
    mockClipboard(t, 'hi');
    await t.pumpWidget(
      plainHost(GlassPasteButton(label: 'Paste code', onPaste: (_) {})),
    );
    await t.pump();
    expect(find.text('Paste code'), findsOneWidget);
    expect(find.text('Paste'), findsNothing);
  }, variant: ios);

  testWidgets('right to left: the glyph is right of the label', (t) async {
    shaderEnv();
    mockClipboard(t, 'hi');
    await t.pumpWidget(
      plainHost(
        GlassPasteButton(onPaste: (_) {}),
        direction: TextDirection.rtl,
      ),
    );
    await t.pump();
    expect(
      t.getCenter(find.byIcon(PasteButtonMetrics.icon)).dx,
      greaterThan(t.getCenter(find.text('Paste')).dx),
    );
  }, variant: ios);

  testWidgets('dark mode builds and still pastes', (t) async {
    shaderEnv();
    mockClipboard(t, 'night');
    final pasted = <String>[];
    await t.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(platformBrightness: Brightness.dark),
        child: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: plainHost(GlassPasteButton(onPaste: pasted.add)),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.text('Paste'));
    await t.pump();
    expect(pasted, ['night']);
  }, variant: ios);

  testWidgets('Material path: a Material button that still pastes', (t) async {
    shaderEnv();
    mockClipboard(t, 'android text');
    final pasted = <String>[];
    await t.pumpWidget(appHost(GlassPasteButton(onPaste: pasted.add)));
    await t.pump();
    expect(find.byType(LiquidGlass), findsNothing);
    await t.tap(find.text('Paste'));
    await t.pump();
    expect(pasted, ['android text']);
  }, variant: android);
}
