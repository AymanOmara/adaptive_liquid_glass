import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/core/glass_environment.dart';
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

  group('systemControl', () {
    UiKitView? systemView(WidgetTester t) {
      final views = t.widgetList<UiKitView>(find.byType(UiKitView));
      return views.isEmpty ? null : views.single;
    }

    testWidgets('iOS 16+: the system paste control replaces the glass', (
      t,
    ) async {
      shaderEnv();
      mockClipboard(t, 'hi');
      await t.pumpWidget(
        plainHost(
          Center(
            child: GlassPasteButton(
              systemControl: true,
              tint: const Color(0xFF34C759),
              onPaste: (_) {},
            ),
          ),
        ),
      );
      await t.pump();
      final view = systemView(t)!;
      expect(view.viewType, 'adaptive_liquid_glass/paste_control');
      expect(view.creationParams, {
        'iconOnly': false,
        'tint': 0xFF34C759,
        'enabled': true,
      });
      expect(find.byType(LiquidGlass), findsNothing);
      expect(t.getSize(find.byType(UiKitView)).height, 44);
    }, variant: ios);

    testWidgets('iconOnly: a 44-point square, the least iOS draws', (t) async {
      shaderEnv();
      mockClipboard(t, 'hi');
      await t.pumpWidget(
        plainHost(
          Center(
            child: GlassPasteButton(
              systemControl: true,
              iconOnly: true,
              onPaste: (_) {},
            ),
          ),
        ),
      );
      await t.pump();
      expect(t.getSize(find.byType(UiKitView)), const Size(44, 44));
      expect(systemView(t)!.creationParams, {
        'iconOnly': true,
        'tint': null,
        'enabled': true,
      });
    }, variant: ios);

    testWidgets('before iOS 16 it keeps the glass button', (t) async {
      GlassPlatform.instance.debugEnvironment = const GlassEnvironment(
        platform: TargetPlatform.iOS,
        iosMajorVersion: 15,
        reduceTransparency: false,
        shaderSupported: true,
      );
      mockClipboard(t, 'hi');
      await t.pumpWidget(
        plainHost(GlassPasteButton(systemControl: true, onPaste: (_) {})),
      );
      await t.pump();
      expect(systemView(t), isNull);
      expect(find.text('Paste'), findsOneWidget);
    }, variant: ios);

    testWidgets('off iOS it keeps the glass button', (t) async {
      shaderEnv();
      mockClipboard(t, 'hi');
      await t.pumpWidget(
        plainHost(GlassPasteButton(systemControl: true, onPaste: (_) {})),
      );
      await t.pump();
      expect(systemView(t), isNull);
      expect(find.text('Paste'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('a system paste reaches onPaste', (t) async {
      shaderEnv();
      mockClipboard(t, 'hi');
      final pasted = <String>[];
      final messenger = t.binding.defaultBinaryMessenger;
      int? id;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        if (call.method == 'create') {
          id = (call.arguments as Map)['id'] as int;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          SystemChannels.platform_views,
          null,
        ),
      );
      await t.pumpWidget(
        plainHost(
          Center(
            child: GlassPasteButton(systemControl: true, onPaste: pasted.add),
          ),
        ),
      );
      await t.pump();
      await messenger.handlePlatformMessage(
        'adaptive_liquid_glass/paste_control_$id',
        const StandardMethodCodec().encodeMethodCall(
          const MethodCall('paste', 'from iOS'),
        ),
        (_) {},
      );
      expect(pasted, ['from iOS']);
    }, variant: ios);
  });
}
