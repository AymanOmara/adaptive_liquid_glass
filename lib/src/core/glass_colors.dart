import 'package:cupertino_ui/cupertino_ui.dart'
    show Color, CupertinoColors, CupertinoDynamicColor;

/// The package's fixed colours.
///
/// Convention: every colour a component draws with is a named constant
/// here, grouped by component under a `// Section` comment, never a
/// `Color(0x…)` / `Colors.x` literal at the call site. iOS's semantic
/// colours are aliased from `CupertinoColors` (they adapt to the theme);
/// measured or fitted values keep their source in the doc comment. The
/// one exception is the fitted glass fill (`GlassVariantConstants.fillColor`),
/// which stays with the rest of the fitted data in `GlassConstants.standard`.
abstract final class GlassColors {
  /// Opaque white: highlights, prominent labels, the lens fill.
  static const Color white = Color(0xFFFFFFFF);

  /// Opaque black, used as a full mask.
  static const Color black = Color(0xFF000000);

  /// Fully transparent.
  static const Color transparent = Color(0x00000000);

  /// Nearly transparent black: keeps a layer the size of its box without
  /// showing.
  static const Color invisible = Color(0x01000000);

  /// `Glass.smoke`'s tint: black at 35%, darkening regular glass into a
  /// smoked pane without hiding what is behind it.
  static const Color smokeTint = Color(0x59000000);

  /// Label on glass over a light background: black at 85%, as iOS's
  /// vibrant primary label.
  static const Color labelOnLight = Color(0xD9000000);

  /// Label on glass over a dark background.
  static const Color labelOnDark = white;

  /// The Reduce Transparency fill in dark mode (iOS's
  /// secondarySystemGroupedBackground, dark).
  static const Color opaqueDark = Color(0xFF1C1C1E);

  /// The Reduce Transparency fill in light mode (iOS's
  /// systemGroupedBackground, light).
  static const Color opaqueLight = Color(0xFFF2F2F7);

  /// The dark tab bar's fill while a lens is held or dragged: more
  /// see-through and brightened like the lens backdrop. Away from the lens
  /// the bar reads about 30 instead of 25 over black, as SwiftUI's
  /// `TabView` (iOS 26.4; BarGlow lights it near the lens).
  static const Color tabBarPressedFill = Color(0xFF4C4C4C);

  /// The dark tab bar's fill while the lens is dragged: SwiftUI's `TabView`
  /// (iOS 26.4) brightens the whole bar as a drag goes on, to about 40 over
  /// black away from the lens.
  static const Color tabBarDraggedFill = Color(0xFF585858);

  /// A control thumb's shadow at rest (black at 12%).
  static const Color thumbShadow = Color(0x1F000000);

  /// A control thumb at rest.
  static const Color thumb = white;

  // Measured from SwiftUI, iOS 26.4 (tool/reference/controls.json).

  /// The toggle's track while off.
  static const CupertinoDynamicColor toggleOff =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFC5C5C7),
        darkColor: Color(0xFF464649),
      );

  /// The toggle's "I" mark (On/Off Labels), over the on track.
  static const Color toggleOnLabel = white;

  /// The toggle's "O" mark (On/Off Labels), over the off track; UIKit's
  /// value, as `CupertinoSwitch` uses it.
  static const CupertinoDynamicColor toggleOffLabel =
      CupertinoDynamicColor.withBrightnessAndContrast(
        color: Color(0xFFB3B3B3),
        darkColor: Color(0xFFB3B3B3),
        highContrastColor: Color(0xFFFFFFFF),
        darkHighContrastColor: Color(0xFFFFFFFF),
      );

  /// The slider's filled track: iOS 26's default accent.
  static const CupertinoDynamicColor sliderFill =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF0088FF),
        darkColor: Color(0xFF0091FF),
      );

  /// The slider's unfilled track.
  static const CupertinoDynamicColor sliderRest =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFE6E6E6),
        darkColor: Color(0xFF191919),
      );

  /// The segmented control's track: iOS's tertiary system fill,
  /// translucent (measured: #EEEEEF on white and #1C1C1F on black from
  /// SwiftUI, #DDDDE1 on UIColorPickerViewController's #ECECEF sheet).
  static const CupertinoDynamicColor segmentTrack =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x1F767680),
        darkColor: Color(0x3D767680),
      );

  /// The segmented control's thumb at rest.
  static const CupertinoDynamicColor segmentThumb =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFFFFFFF),
        darkColor: Color(0xFF5A5A5F),
      );

  /// The dimming behind a sheet: black at 20% (measured: a mid-grey page
  /// goes from 128 to 102).
  static const Color sheetBarrier = Color(0x33000000);

  /// The dimming behind a context menu, light appearance: a blue-black at
  /// 21% (measured from UIKit's: a mid-grey page goes from 128 to
  /// 106/106/110 and a white one to 206/206/210).
  static const Color contextMenuBarrier = Color(0x3618182B);

  /// A dialog button's capsule on the glass: black at 12% (measured: the
  /// card's 211 becomes 186).
  static const Color dialogButtonFill = Color(0x1F000000);

  /// The shadow under an alert or confirmation dialog: black at 17%
  /// (measured on white: 234 at the card's edge, fading over ~120 pt).
  static const Color dialogShadow = Color(0x2B000000);

  /// The stepper's capsule (measured).
  static const CupertinoDynamicColor stepperFill =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFEEEEEF),
        darkColor: Color(0xFF121213),
      );

  /// The stepper's divider (measured).
  static const CupertinoDynamicColor stepperDivider =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFB9B9BC),
        darkColor: Color(0xFF535356),
      );

  // Button

  /// A glass button's label over light content: opaque black, where other
  /// glass labels take [labelOnLight] (measured: SwiftUI's `.glass` button
  /// draws its label 0,0,0 over white; 85% black read 38,38,38).
  static const Color buttonLabelOnLight = black;

  /// A `.bordered` button's fill without a tint, and the fill of a
  /// disabled bordered button (measured on iOS 26.4 over two backgrounds).
  static const CupertinoDynamicColor borderedButtonFill = CupertinoDynamicColor(
    color: Color.fromARGB(41, 120, 120, 128),
    darkColor: Color.fromARGB(82, 120, 120, 128),
    highContrastColor: Color.fromARGB(61, 120, 120, 128),
    darkHighContrastColor: Color.fromARGB(102, 120, 120, 128),
    elevatedColor: Color.fromARGB(41, 120, 120, 128),
    darkElevatedColor: Color.fromARGB(82, 120, 120, 128),
    highContrastElevatedColor: Color.fromARGB(61, 120, 120, 128),
    darkHighContrastElevatedColor: Color.fromARGB(102, 120, 120, 128),
  );

  /// A disabled button's label without glass (measured, iOS 26.4).
  /// High-contrast variants retain Flutter's accessible tertiary label.
  static const CupertinoDynamicColor buttonDisabledLabel =
      CupertinoDynamicColor(
        color: Color.fromARGB(57, 60, 60, 67),
        darkColor: Color.fromARGB(57, 235, 235, 245),
        highContrastColor: Color.fromARGB(96, 60, 60, 67),
        darkHighContrastColor: Color.fromARGB(96, 235, 235, 245),
        elevatedColor: Color.fromARGB(57, 60, 60, 67),
        darkElevatedColor: Color.fromARGB(57, 235, 235, 245),
        highContrastElevatedColor: Color.fromARGB(96, 60, 60, 67),
        darkHighContrastElevatedColor: Color.fromARGB(96, 235, 235, 245),
      );

  /// A `.plain` button's label (iOS's primary label).
  static const CupertinoDynamicColor plainButtonLabel = CupertinoColors.label;

  // Menu

  /// The row under a gliding finger in a glass menu (estimated, not
  /// measured: iOS's highlight is a translucent label-colour fill).
  static const CupertinoDynamicColor menuHighlight =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x1F000000),
        darkColor: Color(0x29FFFFFF),
      );

  /// The divider between a glass menu's sections (measured: 201 on the
  /// light menu's 219, 221 on a submenu's 240; dark estimated).
  static const CupertinoDynamicColor menuSeparator =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x15000000),
        darkColor: Color(0x24FFFFFF),
      );

  /// An open submenu's card over its receded menu (measured: 240 over a
  /// mid-grey page, lighter than the menu's 219; dark estimated).
  static const CupertinoDynamicColor menuSubmenuCard =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xF5F2F2F2),
        darkColor: Color(0xF52C2C2E),
      );

  /// The rounded square behind a menu palette's chosen swatch (measured,
  /// iOS 26.4: 231 on the light menu's 250; dark estimated).
  static const CupertinoDynamicColor menuPaletteSelection =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x14000000),
        darkColor: Color(0x24FFFFFF),
      );

  /// The shadow under an open submenu's card (estimated).
  static const Color menuSubmenuShadow = Color(0x26000000);

  // Focus ring

  /// The keyboard focus ring around focused glass controls: the system
  /// accent (iOS's default blue).
  static const CupertinoDynamicColor focusRing = CupertinoColors.activeBlue;

  // List

  /// A list row while pressed (estimated: iOS's systemGray4).
  static const CupertinoDynamicColor listRowPressed =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFD1D1D6),
        darkColor: Color(0xFF3A3A3C),
      );

  /// A list row's leading icon: iOS 26's default accent (measured light;
  /// dark as the slider's measured accent).
  static const CupertinoDynamicColor listIcon =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF0088FF),
        darkColor: Color(0xFF0091FF),
      );

  /// A list row's value text (measured light: black at 50% on the white
  /// cell; dark estimated).
  static const CupertinoDynamicColor listValue =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x80000000),
        darkColor: Color(0x80FFFFFF),
      );

  /// The hairline between list rows (measured light; dark estimated).
  static const CupertinoDynamicColor listSeparator =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFE8E8E8),
        darkColor: Color(0xFF38383A),
      );

  /// A list section's opaque cell when the glass is off (iOS's
  /// secondarySystemGroupedBackground).
  static const CupertinoDynamicColor listSectionBackground =
      CupertinoColors.secondarySystemGroupedBackground;

  /// A picker's navigation-link page behind its list (iOS's
  /// systemGroupedBackground).
  static const CupertinoDynamicColor pickerPageBackground =
      CupertinoColors.systemGroupedBackground;

  /// A form's page behind its sections (iOS's systemGroupedBackground).
  static const CupertinoDynamicColor formBackground =
      CupertinoColors.systemGroupedBackground;

  /// A group box's platter (iOS's secondarySystemBackground).
  static const CupertinoDynamicColor groupBoxBackground =
      CupertinoColors.secondarySystemBackground;

  /// A group box's platter inside another group box (iOS's
  /// tertiarySystemBackground).
  static const CupertinoDynamicColor groupBoxNestedBackground =
      CupertinoColors.tertiarySystemBackground;

  /// A plain list's page (iOS's systemBackground).
  static const CupertinoDynamicColor plainListBackground =
      CupertinoColors.systemBackground;

  /// The hairline between a plain list's rows (both measured, iOS 26.4:
  /// it is lighter in dark mode than [listSeparator] on a grouped cell).
  static const CupertinoDynamicColor plainListSeparator =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFE8E8E8),
        darkColor: Color(0xFF2A2A2C),
      );

  /// A sidebar list's page (iOS's systemGroupedBackground).
  static const CupertinoDynamicColor sidebarListBackground =
      CupertinoColors.systemGroupedBackground;

  /// A sidebar list's selected row (black at 12%, as the sidebar tab
  /// bar's; dark estimated).
  static const CupertinoDynamicColor sidebarListSelection =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x1F000000),
        darkColor: Color(0x29FFFFFF),
      );

  /// CupertinoTheme's default primary colour. A list row's icon uses
  /// [listIcon] while the theme keeps this default.
  static const CupertinoDynamicColor listDefaultAccent =
      CupertinoColors.activeBlue;

  // Tab bar (measured from SwiftUI TabView, iOS 26.4, over white / black)

  /// The selected tab's icon and label (reads 0,126,245 on the white bar
  /// and 27,172,255 on the black one).
  static const CupertinoDynamicColor tabBarSelected =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF007EF5),
        darkColor: Color(0xFF1BACFF),
      );

  /// Unselected tabs (black at 90% / white at 95%: 25 on the light bar,
  /// 243 on the dark one).
  static const CupertinoDynamicColor tabBarLabel =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xE6000000),
        darkColor: Color(0xF2FFFFFF),
      );

  /// [tabBarSelected] on iOS 27.
  static const CupertinoDynamicColor tabBarSelectedIos27 =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF0082F8),
        darkColor: Color(0xFF0697FF),
      );

  /// [tabBarLabel] on iOS 27: solid.
  static const CupertinoDynamicColor tabBarLabelIos27 =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF000000),
        darkColor: Color(0xFFFFFFFF),
      );

  /// The pill behind the selected tab at rest (black at 7% / white at
  /// 14.5%: 235 on the light bar, 53 on the dark one).
  static const CupertinoDynamicColor tabBarPill =
      CupertinoDynamicColor.withBrightness(
        color: Color(0x12000000),
        darkColor: Color(0x25FFFFFF),
      );

  /// The tab bar's shadow in shader mode, at full strength (BarShadow
  /// scales it by TabBarMetrics.shadowOpacity).
  static const Color tabBarShadow = Color(0xFF000000);

  // System colours (iOS 26; public as GlassSystemColors)

  /// iOS 26's red: destructive actions, badges (measured light; dark from
  /// Apple's iOS 26 palette).
  static const CupertinoDynamicColor systemRed =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFFF383C),
        darkColor: Color(0xFFFF4245),
      );

  /// iOS 26's blue: the default accent (measured light and dark).
  static const CupertinoDynamicColor systemBlue =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF0088FF),
        darkColor: Color(0xFF0091FF),
      );

  /// iOS 26's orange (measured light; dark from Apple's palette).
  static const CupertinoDynamicColor systemOrange =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFFF8D28),
        darkColor: Color(0xFFFF9230),
      );

  /// iOS 26's green: a toggle that is on (measured light; dark from
  /// Apple's palette).
  static const CupertinoDynamicColor systemGreen =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF34C759),
        darkColor: Color(0xFF30D158),
      );

  /// iOS 26's purple (measured light from the gap-edge SwiftUI capture;
  /// dark from Apple's iOS 26 palette).
  static const CupertinoDynamicColor systemPurple =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFCB30E0),
        darkColor: Color(0xFFDB34F2),
      );

  /// iOS 26's cyan (measured light; dark from Apple's palette).
  static const CupertinoDynamicColor systemCyan =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF00C0E8),
        darkColor: Color(0xFF3CD3FE),
      );

  /// iOS 26's teal (measured light; dark from Apple's palette).
  static const CupertinoDynamicColor systemTeal =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF00C3D0),
        darkColor: Color(0xFF00D2E0),
      );

  // Text (iOS's semantic label colours, shared by components)

  /// Primary text: titles, values, glyphs.
  static const CupertinoDynamicColor label = CupertinoColors.label;

  /// Secondary text: subtitles, footers, placeholders' icons.
  static const CupertinoDynamicColor secondaryLabel =
      CupertinoColors.secondaryLabel;

  /// Tertiary text: disabled content, placeholders.
  static const CupertinoDynamicColor tertiaryLabel =
      CupertinoColors.tertiaryLabel;

  // Sheet

  /// A sheet's opaque surface when the glass is off (iOS's
  /// systemBackground).
  static const CupertinoDynamicColor sheetBackground =
      CupertinoColors.systemBackground;

  // Full-screen cover

  /// A full-screen cover's default page colour (iOS's systemBackground).
  static const CupertinoDynamicColor fullScreenCoverBackground =
      CupertinoColors.systemBackground;

  // Text field

  /// A text field's error message (iOS's systemRed).
  static const CupertinoDynamicColor textFieldError = CupertinoColors.systemRed;

  // Swipe actions

  /// The platter revealed behind a swiped row (SwiftUI: #E5E5EA in light
  /// mode, iOS's systemGrey5).
  static const CupertinoDynamicColor swipePlatter = CupertinoColors.systemGrey5;

  /// A swipe action's fill when it sets no colour (iOS's systemGrey).
  static const CupertinoDynamicColor swipeActionDefault =
      CupertinoColors.systemGrey;

  // Progress

  /// A progress indicator's unfilled track (iOS's tertiarySystemFill).
  static const CupertinoDynamicColor progressTrack =
      CupertinoColors.tertiarySystemFill;

  // Gauge

  /// A gauge's unfilled track (iOS's tertiarySystemFill).
  static const CupertinoDynamicColor gaugeTrack =
      CupertinoColors.tertiarySystemFill;

  // Refresh

  /// The pull-to-refresh spinner's spokes (measured on iOS 26.4: #6E6E6E
  /// at the head spoke on white; dark #888893, fitted so the twin's head
  /// spoke on black matches UIKit's, 78, 78, 85 in the frame dumps).
  static const CupertinoDynamicColor refreshSpinner =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFF6E6E6E),
        darkColor: Color(0xFF888893),
      );

  // Toast

  /// A toast's action button text (iOS's systemBlue).
  static const CupertinoDynamicColor toastAction = CupertinoColors.systemBlue;

  // ColorPicker: measured on UIColorPickerViewController (iOS 26.4, light
  // and dark system appearance; `-controls colorrow`, the sheet opened by a
  // tap; tool/reference/measure_components.py `color_sheet_colours`).

  /// The ring around the selected grid swatch, inside its edge (measured:
  /// white in light, #1C1C1E in dark, the field's fill).
  static const CupertinoDynamicColor colorPickerSelection =
      CupertinoDynamicColor.withBrightness(
        color: white,
        darkColor: Color(0xFF1C1C1E),
      );

  /// The ring around the spectrum and hue bar thumbs (measured: white,
  /// light and dark).
  static const Color colorPickerThumbRing = white;

  /// The checkerboard's grey cells under a translucent colour; the others
  /// are clear, showing the sheet (measured: #D9D9D9 in light and dark).
  static const Color colorPickerChecker = Color(0xFFD9D9D9);

  /// A value field's fill (measured: white, and #1C1C1E in dark).
  static const CupertinoDynamicColor colorPickerField =
      CupertinoDynamicColor.withBrightness(
        color: white,
        darkColor: Color(0xFF1C1C1E),
      );

  /// The 1-px line above the current colour (measured: #D7D7DA on the
  /// light sheet's #ECECEF; in dark white at 13%, #2F2F2F on #0F0F0F).
  static const CupertinoDynamicColor colorPickerSeparator =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFD7D7DA),
        darkColor: Color(0x22FFFFFF),
      );

  /// The saved colours' "+" circle (measured: #D9D9D9, light and dark).
  static const Color colorPickerAddFill = Color(0xFFD9D9D9);

  /// The saved colours' "+" glyph (measured: #4A4A4A, light and dark).
  static const Color colorPickerAddGlyph = Color(0xFF4A4A4A);

  /// The eyedropper loupe's shadow (fitted: black at 31%).
  static const Color colorPickerLoupeShade = Color(0x4F000000);

  /// The loupe's ring and centre outline over a light colour (measured:
  /// #979797; white over a darker one).
  static const Color colorPickerLoupeRingOnLight = Color(0xFF979797);

  /// The loupe's grid over a light colour (measured: black at 40%).
  static const Color colorPickerLoupeGridOnLight = Color(0x66000000);

  /// The loupe's grid over a darker colour (measured: white at 70%).
  static const Color colorPickerLoupeGridOnDark = Color(0xB3FFFFFF);

  /// The hex row's label (measured: the system blue).
  static const CupertinoDynamicColor colorPickerHexLabel = systemBlue;
}
