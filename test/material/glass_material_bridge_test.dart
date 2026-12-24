// Wirdi gap 13: the package under an app built on flutter/material
// (MaterialApp or GetMaterialApp), with no material_ui theme or
// localization delegates of its own.
// ignore_for_file: deprecated_member_use

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/src/platform/glass_platform.dart';
import 'package:adaptive_liquid_glass/src/shader/glass_program.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

import '../api/hosts.dart';

const _seed = legacy.Color(0xFF00695C);

legacy.ThemeData _theme(legacy.Brightness b) => legacy.ThemeData(
  colorScheme: legacy.ColorScheme.fromSeed(seedColor: _seed, brightness: b),
);

/// A flutter/material app, its page a flutter/material Scaffold, with
/// the bridge in its builder.
legacy.Widget _app(
  legacy.Widget body, {
  legacy.ThemeMode themeMode = legacy.ThemeMode.light,
  legacy.Locale? locale,
}) => legacy.MaterialApp(
  theme: _theme(legacy.Brightness.light),
  darkTheme: _theme(legacy.Brightness.dark),
  themeMode: themeMode,
  locale: locale,
  supportedLocales: const [legacy.Locale('en'), legacy.Locale('ar')],
  localizationsDelegates: const [
    // What a flutter/material app lists: nothing from material_ui.
    _LegacyDelegates.material,
    _LegacyDelegates.widgets,
  ],
  builder: GlassMaterialBridge.builder,
  home: legacy.Scaffold(body: legacy.Center(child: body)),
);

/// flutter/material's own delegates, as flutter_localizations gives them.
abstract final class _LegacyDelegates {
  static const material = legacy.DefaultMaterialLocalizations.delegate;
  static const widgets = legacy.DefaultWidgetsLocalizations.delegate;
}

void main() {
  setUp(() => GlassProgram.instance.debugReset(skipLoad: true));
  tearDown(() => GlassPlatform.instance.debugReset());

  testWidgets('the theme reaches material_ui, light and dark', (t) async {
    shaderEnv();
    late legacy.BuildContext inner;
    for (final mode in [legacy.ThemeMode.light, legacy.ThemeMode.dark]) {
      await t.pumpWidget(
        _app(
          legacy.Builder(
            builder: (context) {
              inner = context;
              return const legacy.SizedBox();
            },
          ),
          themeMode: mode,
        ),
      );
      await t.pumpAndSettle();
      final expected = legacy.Theme.of(inner).colorScheme;
      final scheme = modern.Theme.of(inner).colorScheme;
      expect(scheme.brightness, expected.brightness);
      expect(scheme.primary, expected.primary);
      expect(scheme.surface, expected.surface);
      expect(modern.MaterialLocalizations.of(inner).okButtonLabel, 'OK');
    }
  }, variant: android);

  testWidgets('the Material switch row works on a flutter/material page', (
    t,
  ) async {
    shaderEnv();
    var on = false;
    await t.pumpWidget(
      _app(
        legacy.StatefulBuilder(
          builder: (context, setState) => GlassToggleListTile(
            title: const legacy.Text('Notifications'),
            value: on,
            onChanged: (v) => setState(() => on = v),
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);
    await t.tap(find.text('Notifications'));
    await t.pump();
    expect(on, isTrue);
    final tile = t.widget<modern.SwitchListTile>(
      find.byType(modern.SwitchListTile),
    );
    expect(
      modern.Theme.of(t.element(find.byType(modern.SwitchListTile)))
          .colorScheme
          .primary,
      legacy.ColorScheme.fromSeed(seedColor: _seed).primary,
    );
    expect(tile.value, isTrue);
  }, variant: android);

  testWidgets('slider, text field and search field build', (t) async {
    shaderEnv();
    await t.pumpWidget(
      _app(
        legacy.Column(
          mainAxisSize: legacy.MainAxisSize.min,
          children: [
            GlassSlider(value: 0.4, onChanged: (_) {}),
            const GlassTextField(placeholder: 'Name'),
            GlassSearchField(onChanged: (_) {}),
          ],
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(find.byType(modern.Slider), findsOneWidget);
  }, variant: android);

  testWidgets('alerts, prompts and pickers open and close', (t) async {
    shaderEnv();
    late legacy.BuildContext page;
    await t.pumpWidget(
      _app(
        legacy.Builder(
          builder: (context) {
            page = context;
            return const legacy.SizedBox();
          },
        ),
      ),
    );

    final alert = showGlassAlert(context: page, title: 'Saved');
    await t.pumpAndSettle();
    expect(find.byType(modern.AlertDialog), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect((await alert)?.label, 'OK');

    final prompt = showGlassTextPrompt(context: page, title: 'Rename');
    await t.pumpAndSettle();
    await t.enterText(find.byType(legacy.EditableText), 'Fajr');
    await t.pump();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(await prompt, 'Fajr');

    final time = showGlassTimePicker(
      context: page,
      initialTime: const GlassTimeOfDay(hour: 4, minute: 50),
    );
    await t.pumpAndSettle();
    expect(find.byType(modern.TimePickerDialog), findsOneWidget);
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();
    expect(await time, const GlassTimeOfDay(hour: 4, minute: 50));

    final sheet = showGlassScrollableSheet<void>(
      context: page,
      builder: (context, controller) => legacy.ListView(
        controller: controller,
        children: const [legacy.Text('Al-Fatiha')],
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Al-Fatiha'), findsOneWidget);
    legacy.Navigator.of(page).pop();
    await t.pumpAndSettle();
    await sheet;
  }, variant: android);

  testWidgets('Arabic: material_ui labels in the app locale', (t) async {
    shaderEnv();
    late legacy.BuildContext inner;
    await t.pumpWidget(
      legacy.MaterialApp(
        locale: const legacy.Locale('ar'),
        supportedLocales: const [legacy.Locale('ar')],
        localizationsDelegates: const [
          legacy.DefaultWidgetsLocalizations.delegate,
        ],
        builder: GlassMaterialBridge.builder,
        home: legacy.Builder(
          builder: (context) {
            inner = context;
            return const legacy.SizedBox();
          },
        ),
      ),
    );
    // The test app has no Arabic flutter/material delegate (a real app
    // lists flutter_localizations'), so flutter/material warns once.
    t.takeException();
    await t.pumpAndSettle();
    expect(modern.MaterialLocalizations.of(inner).okButtonLabel, isNot('OK'));
  }, variant: android);

  testWidgets('a reading direction set above the bridge is kept', (t) async {
    shaderEnv();
    late legacy.BuildContext inner;
    await t.pumpWidget(
      legacy.MaterialApp(
        builder: (context, child) => legacy.Directionality(
          textDirection: legacy.TextDirection.rtl,
          child: GlassMaterialBridge(child: child!),
        ),
        home: legacy.Builder(
          builder: (context) {
            inner = context;
            return const legacy.SizedBox();
          },
        ),
      ),
    );
    expect(legacy.Directionality.of(inner), legacy.TextDirection.rtl);
  }, variant: android);

  testWidgets('under a material_ui app the bridge changes nothing', (t) async {
    shaderEnv();
    late legacy.BuildContext inner;
    final theme = modern.ThemeData(
      colorScheme: modern.ColorScheme.fromSeed(seedColor: modern.Colors.pink),
    );
    await t.pumpWidget(
      modern.MaterialApp(
        theme: theme,
        builder: GlassMaterialBridge.builder,
        home: legacy.Builder(
          builder: (context) {
            inner = context;
            return const legacy.SizedBox();
          },
        ),
      ),
    );
    expect(
      modern.Theme.of(inner).colorScheme.primary,
      theme.colorScheme.primary,
    );
  }, variant: android);

  // Wirdi's own rows are flutter/material ListTiles: they need that
  // library's Material, which the package's surfaces did not carry.
  for (final material in [false, true]) {
    testWidgets('flutter/material rows build in sheets and alerts '
        '(${material ? 'Material' : 'glass'} path)', (t) async {
      shaderEnv();
      final mode = material ? GlassRenderMode.material : null;
      late legacy.BuildContext page;
      await t.pumpWidget(
        _app(
          legacy.Builder(
            builder: (context) {
              page = context;
              return const legacy.SizedBox();
            },
          ),
        ),
      );
      legacy.Widget row(String text) =>
          legacy.ListTile(title: legacy.Text(text), onTap: () {});

      showGlassSheet<void>(
        context: page,
        mode: mode,
        builder: (_) => row('Sheet row'),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Sheet row'), findsOneWidget);
      legacy.Navigator.of(page).pop();
      await t.pumpAndSettle();

      showGlassScrollableSheet<void>(
        context: page,
        mode: mode,
        builder: (_, controller) => legacy.ListView(
          controller: controller,
          children: [row('List row')],
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('List row'), findsOneWidget);
      legacy.Navigator.of(page).pop();
      await t.pumpAndSettle();

      showGlassAlert(
        context: page,
        title: 'Pick',
        mode: mode,
        content: row('Alert row'),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('Alert row'), findsOneWidget);
    }, variant: material ? android : ios);
  }
}
