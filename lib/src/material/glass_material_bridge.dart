// The bridge reads the app's flutter/material theme on purpose: it is for
// apps that have not moved to material_ui yet.
// ignore_for_file: deprecated_member_use

import 'package:cupertino_ui/cupertino_ui.dart' as cu;
import 'package:flutter/material.dart' as legacy;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as modern;

import '../core/legacy_surface.dart';

/// Lets the package's Material fallbacks (and its dialogs, pickers and
/// sheets) draw in the theme and language of an app built on
/// `package:flutter/material.dart` — a `MaterialApp` or `GetMaterialApp`
/// — without a second theme or extra localization delegates.
///
/// Since Flutter 3.47 Material lives in `package:material_ui`, which has
/// its own `Theme` and `MaterialLocalizations`. Under an app on the old
/// library those are missing: the fallbacks would draw in the default
/// light theme and a Material dialog would find no localizations. Put the
/// bridge in the app's `builder` once:
///
/// ```dart
/// GetMaterialApp(
///   theme: lightTheme,
///   darkTheme: darkTheme,
///   builder: GlassMaterialBridge.builder,
///   home: const HomePage(),
/// );
/// ```
///
/// or chain it with a builder the app already has:
///
/// ```dart
/// builder: (context, child) =>
///     GlassMaterialBridge(child: EasyLoading.init()(context, child)),
/// ```
///
/// The bridge copies the app's colour scheme, text theme, platform,
/// visual density, scaffold, canvas, card and divider colours and its
/// Cupertino override colour into a `material_ui` theme, and adds
/// `material_ui`'s and `cupertino_ui`'s localizations for the app's
/// locale. It follows the app's theme as it changes (light and dark).
/// Under an app that already uses `material_ui` it changes nothing.
class GlassMaterialBridge extends StatelessWidget {
  /// Bridges [child], usually the app's navigator.
  const GlassMaterialBridge({super.key, required this.child});

  /// For `MaterialApp.builder`: wraps the app's navigator in a bridge.
  static Widget builder(BuildContext context, Widget? child) =>
      GlassMaterialBridge(child: child ?? const SizedBox.shrink());

  /// The subtree that gets the theme and localizations.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // An app on material_ui already has what the package needs.
    if (context.findAncestorWidgetOfExactType<modern.Theme>() != null) {
      return child;
    }
    return modern.Theme(
      data: glassThemeFromLegacy(legacy.Theme.of(context)),
      child: Localizations.override(
        context: context,
        delegates: const [
          modern.GlobalMaterialLocalizations.delegate,
          cu.GlobalCupertinoLocalizations.delegate,
        ],
        // Localizations sets the locale's own direction; an app may have
        // set another above the bridge.
        child: Directionality(
          textDirection: Directionality.of(context),
          child: GlassLegacySurfaceScope(wrap: _legacyMaterial, child: child),
        ),
      ),
    );
  }
}

// The old library's widgets need its own Material: the package's
// surfaces carry material_ui's. It keeps the surface's text style.
Widget _legacyMaterial(Widget child) => Builder(
  builder: (context) => legacy.Material(
    type: legacy.MaterialType.transparency,
    textStyle: DefaultTextStyle.of(context).style,
    child: child,
  ),
);

/// The `material_ui` theme matching a `flutter/material` [theme]: what
/// [GlassMaterialBridge] puts above the app.
modern.ThemeData glassThemeFromLegacy(legacy.ThemeData theme) {
  final s = theme.colorScheme;
  final t = theme.textTheme;
  final cupertinoPrimary = theme.cupertinoOverrideTheme?.primaryColor;
  return modern.ThemeData(
    platform: theme.platform,
    useMaterial3: theme.useMaterial3,
    visualDensity: modern.VisualDensity(
      horizontal: theme.visualDensity.horizontal,
      vertical: theme.visualDensity.vertical,
    ),
    scaffoldBackgroundColor: theme.scaffoldBackgroundColor,
    canvasColor: theme.canvasColor,
    cardColor: theme.cardColor,
    dividerColor: theme.dividerColor,
    cupertinoOverrideTheme: cupertinoPrimary == null
        ? null
        : cu.NoDefaultCupertinoThemeData(primaryColor: cupertinoPrimary),
    colorScheme: modern.ColorScheme(
      brightness: s.brightness,
      primary: s.primary,
      onPrimary: s.onPrimary,
      primaryContainer: s.primaryContainer,
      onPrimaryContainer: s.onPrimaryContainer,
      primaryFixed: s.primaryFixed,
      primaryFixedDim: s.primaryFixedDim,
      onPrimaryFixed: s.onPrimaryFixed,
      onPrimaryFixedVariant: s.onPrimaryFixedVariant,
      secondary: s.secondary,
      onSecondary: s.onSecondary,
      secondaryContainer: s.secondaryContainer,
      onSecondaryContainer: s.onSecondaryContainer,
      secondaryFixed: s.secondaryFixed,
      secondaryFixedDim: s.secondaryFixedDim,
      onSecondaryFixed: s.onSecondaryFixed,
      onSecondaryFixedVariant: s.onSecondaryFixedVariant,
      tertiary: s.tertiary,
      onTertiary: s.onTertiary,
      tertiaryContainer: s.tertiaryContainer,
      onTertiaryContainer: s.onTertiaryContainer,
      tertiaryFixed: s.tertiaryFixed,
      tertiaryFixedDim: s.tertiaryFixedDim,
      onTertiaryFixed: s.onTertiaryFixed,
      onTertiaryFixedVariant: s.onTertiaryFixedVariant,
      error: s.error,
      onError: s.onError,
      errorContainer: s.errorContainer,
      onErrorContainer: s.onErrorContainer,
      surface: s.surface,
      onSurface: s.onSurface,
      surfaceDim: s.surfaceDim,
      surfaceBright: s.surfaceBright,
      surfaceContainerLowest: s.surfaceContainerLowest,
      surfaceContainerLow: s.surfaceContainerLow,
      surfaceContainer: s.surfaceContainer,
      surfaceContainerHigh: s.surfaceContainerHigh,
      surfaceContainerHighest: s.surfaceContainerHighest,
      onSurfaceVariant: s.onSurfaceVariant,
      outline: s.outline,
      outlineVariant: s.outlineVariant,
      shadow: s.shadow,
      scrim: s.scrim,
      inverseSurface: s.inverseSurface,
      onInverseSurface: s.onInverseSurface,
      inversePrimary: s.inversePrimary,
      surfaceTint: s.surfaceTint,
    ),
    textTheme: modern.TextTheme(
      displayLarge: t.displayLarge,
      displayMedium: t.displayMedium,
      displaySmall: t.displaySmall,
      headlineLarge: t.headlineLarge,
      headlineMedium: t.headlineMedium,
      headlineSmall: t.headlineSmall,
      titleLarge: t.titleLarge,
      titleMedium: t.titleMedium,
      titleSmall: t.titleSmall,
      bodyLarge: t.bodyLarge,
      bodyMedium: t.bodyMedium,
      bodySmall: t.bodySmall,
      labelLarge: t.labelLarge,
      labelMedium: t.labelMedium,
      labelSmall: t.labelSmall,
    ),
  );
}
