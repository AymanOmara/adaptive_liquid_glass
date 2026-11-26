import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:adaptive_liquid_glass/testing.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'borrowed_twins.dart';
import 'gap_twins.dart';
import 'inspector_safe_area_page_demo.dart';
import 'list_form_twins.dart';
import 'nested_glass_twin.dart';
import 'new_component_twins.dart';
import 'plain_list_demo.dart';
import 'system_buttons_twin.dart';

/// `flutter run -t lib/reference_twin.dart --dart-define=SCENE=<name>`, or
/// the example app launched with `-twin <name>`:
/// this package's components laid out exactly as the SwiftUI reference
/// scenes in `ios/Runner/ControlScenes.swift`, so
/// `tool/reference/measure_components.py` measures both the same way.
/// Scenes: controls, toolbar, accessory, sheet, sheetlarge, menu, search,
/// swipe, swipetall, swipeone, swipeonedark, alert, dialog, popover, stepper, picker, datepicker,
/// searchtab, disclosure, emptystate, fullscreencover, gauge; and
/// borrowedTwin's (tabbar, tabbarphoto, tabbardark, tabbarphotodark,
/// badge…).
void main() => runApp(const ReferenceTwin());

/// The twin app.
class ReferenceTwin extends StatelessWidget {
  /// Creates the app.
  const ReferenceTwin({
    super.key,
    this.scene = const String.fromEnvironment(
      'SCENE',
      defaultValue: 'controls',
    ),
    this.mode,
    this.constants = GlassConstants.standard,
  });

  /// The scene to show; the main app passes `-twin <name>` here.
  final String scene;

  /// The glass path (`-mode shader|native|auto`); null is the default.
  final String? mode;

  /// The glass constants (`-constants <json>`); standard by default.
  final GlassConstants constants;

  @override
  Widget build(BuildContext context) {
    twinCustomBar = mode == 'custom';
    return _build(context);
  }

  Widget _build(BuildContext context) => LiquidGlassTheme(
    data: LiquidGlassThemeData(
      constants: constants,
      defaultMode: switch (mode) {
        'shader' => GlassRenderMode.shader,
        'native' || 'custom' => GlassRenderMode.native,
        _ => GlassRenderMode.auto,
      },
    ),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.light),
      themeMode: ThemeMode.light,
      // The whole app dark, routes included (the colour sheet is one), as
      // the SwiftUI reference under a dark system appearance.
      builder: scene == 'colorrowdark'
          ? (context, child) => _dark(context, child!)
          : null,
      home: switch (scene) {
        'systembuttons' => const SystemButtonsTwin(dark: false),
        'systembuttonsdark' => const SystemButtonsTwin(dark: true),
        'toolbar' => const _Toolbar(),
        'accessory' => const _Accessory(),
        'sheet' => const _Sheet(large: false),
        'sheetlarge' => const _Sheet(large: true),
        'menu' => const _Menu(),
        'search' => const _Search(),
        'alert' => const _Dialog(confirmation: false),
        'dialog' => const _Dialog(confirmation: true),
        'popover' => const _Popover(),
        'stepper' => const _Stepper(),
        'picker' => const _Picker(),
        'datepicker' => const _DatePicker(),
        'searchtab' => const _SearchTab(),
        'swipe' => const _Swipe(tall: false),
        'swipetall' => const _Swipe(tall: true),
        'swipeone' => const _SwipeOne(dark: false),
        'swipeonedark' => const _SwipeOne(dark: true),
        _ =>
          gapTwin(scene) ??
              nestedGlassTwin(scene) ??
              borrowedTwin(scene) ??
              newComponentTwin(scene) ??
              listFormTwin(scene) ??
              inspectorSafeAreaPageTwin(scene) ??
              plainListTwin(scene) ??
              const _Controls(),
      },
    ),
  );
}

/// [child] centred at ([x], [y]) in screen points.
/// (SwiftUI's label-hidden Toggle draws 1.17 pt right of its position, so
/// the toggles are placed at 202.17.)
Widget _at(double x, double y, Widget child) => Positioned(
  left: x - 200,
  top: y - 100,
  width: 400,
  height: 200,
  child: Center(child: child),
);

/// [child] in dark mode.
Widget _dark(BuildContext context, Widget child) => MediaQuery(
  data: MediaQuery.of(context).copyWith(platformBrightness: Brightness.dark),
  child: CupertinoTheme(
    data: const CupertinoThemeData(brightness: Brightness.dark),
    child: child,
  ),
);

class _Controls extends StatefulWidget {
  const _Controls();

  @override
  State<_Controls> createState() => _ControlsState();
}

class _ControlsState extends State<_Controls> {
  bool _on = true;
  bool _off = false;
  double _value = 0.5;
  int _segment = 1;

  Widget get _picker => SizedBox(
    width: 300,
    child: GlassSegmentedControl<int>(
      segments: const [
        GlassSegment(value: 0, label: Text('Day')),
        GlassSegment(value: 1, label: Text('Week')),
        GlassSegment(value: 2, label: Text('Month')),
      ],
      selected: _segment,
      onChanged: (v) => setState(() => _segment = v),
    ),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 450,
          height: 100,
          child: ColoredBox(color: Colors.black),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 600,
          height: 200,
          child: ColoredBox(color: Colors.black),
        ),
        _at(
          202.17,
          100,
          GlassToggle(value: _on, onChanged: (v) => setState(() => _on = v)),
        ),
        _at(
          202.17,
          200,
          GlassToggle(value: _off, onChanged: (v) => setState(() => _off = v)),
        ),
        _at(
          201,
          300,
          SizedBox(
            width: 300,
            child: GlassSlider(
              value: _value,
              onChanged: (v) => setState(() => _value = v),
            ),
          ),
        ),
        // SwiftUI's picker lands 0.67 pt below its position.
        _at(201, 400.67, _picker),
        _at(201, 500.67, _dark(context, _picker)),
        _at(
          202.17,
          640,
          _dark(
            context,
            GlassToggle(
              value: _off,
              onChanged: (v) => setState(() => _off = v),
            ),
          ),
        ),
        _at(
          201,
          740,
          _dark(
            context,
            SizedBox(
              width: 300,
              child: GlassSlider(
                value: _value,
                onChanged: (v) => setState(() => _value = v),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Toolbar extends StatelessWidget {
  const _Toolbar();

  @override
  Widget build(BuildContext context) => GlassScaffold(
    backgroundColor: Colors.white,
    toolbar: GlassToolbar(
      children: [
        GlassButton.icon(
          onPressed: () {},
          icon: CupertinoIcons.reply,
          semanticLabel: 'Reply',
        ),
        GlassButton.icon(
          onPressed: () {},
          icon: CupertinoIcons.flag_fill,
          semanticLabel: 'Flag',
        ),
        const GlassToolbarSpacer(),
        GlassButton.icon(
          onPressed: () {},
          icon: CupertinoIcons.square_pencil,
          semanticLabel: 'Compose',
        ),
      ],
    ),
    body: const SizedBox.expand(),
  );
}

class _Accessory extends StatefulWidget {
  const _Accessory();

  @override
  State<_Accessory> createState() => _AccessoryState();
}

/// Keeps the selection, as SwiftUI's `TabView` does.
class _AccessoryState extends State<_Accessory> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => GlassScaffold(
    backgroundColor: Colors.white,
    tabBar: GlassTabBar(
      items: [
        GlassTabBarItem.symbol(
          'house.fill',
          fallback: CupertinoIcons.house_fill,
          label: 'Home',
        ),
        GlassTabBarItem.symbol(
          'music.note',
          fallback: CupertinoIcons.music_note,
          label: 'Music',
        ),
        GlassTabBarItem.symbol(
          'gearshape.fill',
          fallback: CupertinoIcons.gear_solid,
          label: 'Settings',
        ),
      ],
      selectedIndex: _tab,
      onSelected: (i) => setState(() => _tab = i),
      mode: twinBarMode(context),
      labelMaxTextScale: twinLabelMaxTextScale,
    ),
    bottomAccessory: const GlassBottomAccessory(
      child: Row(
        children: [
          // SF Symbols lay out narrower than their 20-pt CupertinoIcons
          // stand-ins: the reference's music.note frame is 14.33 pt wide,
          // play.fill's 13.33 (from its ink, @3x). The glyphs overhang.
          _SymbolFrame(width: 14.33, icon: CupertinoIcons.music_note),
          SizedBox(width: 8),
          Text('Now Playing'),
          Spacer(),
          _SymbolFrame(width: 13.33, icon: CupertinoIcons.play_fill),
        ],
      ),
    ),
    body: const SizedBox.expand(),
  );
}

/// [icon] laid out [width] wide, as the SF Symbol it stands in for.
class _SymbolFrame extends StatelessWidget {
  const _SymbolFrame({required this.width, required this.icon});

  final double width;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: OverflowBox(maxWidth: double.infinity, child: Icon(icon)),
  );
}

class _Sheet extends StatefulWidget {
  const _Sheet({required this.large});

  final bool large;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => showGlassSheet<void>(
        context: context,
        detents: [
          widget.large ? GlassSheetDetent.large : GlassSheetDetent.medium,
        ],
        builder: (_) => const Align(
          alignment: AlignmentDirectional.topStart,
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Glass sheet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF808080), child: SizedBox.expand());
}

class _Menu extends StatelessWidget {
  const _Menu();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF808080),
    extendBodyBehindAppBar: true,
    appBar: GlassNavigationBar(
      actions: [
        GlassMenuButton(
          icon: CupertinoIcons.ellipsis,
          semanticLabel: 'More',
          items: [
            GlassMenuItem(
              label: 'Copy',
              icon: CupertinoIcons.doc_on_doc,
              onSelected: () {},
            ),
            GlassMenuItem(
              label: 'Share',
              icon: CupertinoIcons.square_arrow_up,
              onSelected: () {},
            ),
            GlassMenuItem(
              label: 'Delete',
              icon: CupertinoIcons.trash,
              destructive: true,
              onSelected: () {},
            ),
          ],
        ),
      ],
    ),
    body: const SizedBox.expand(),
  );
}

class _Search extends StatelessWidget {
  const _Search();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFFF2F2F7),
    child: Stack(
      children: [
        // SwiftUI floats the field 28 pt from the sides and bottom.
        Positioned(left: 28, right: 28, bottom: 28, child: GlassSearchField()),
      ],
    ),
  );
}

class _Swipe extends StatelessWidget {
  const _Swipe({required this.tall});

  final bool tall;

  @override
  Widget build(BuildContext context) {
    // The rows start where SwiftUI's plain List puts them: row 1 at 116
    // (54-pt rows) or 132.67 (70.67-pt rows).
    final height = tall ? 70.67 : 54.0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: EdgeInsets.only(top: (tall ? 132.67 : 116) - height),
        children: [
          for (var i = 0; i < 12; i++)
            GlassSwipeActions(
              key: ValueKey(i),
              leading: [
                GlassSwipeAction(
                  icon: CupertinoIcons.pin_fill,
                  label: 'Pin',
                  color: GlassSystemColors.orange,
                  onPressed: () {},
                ),
              ],
              trailing: [
                GlassSwipeAction(
                  icon: CupertinoIcons.trash_fill,
                  label: 'Delete',
                  destructive: true,
                  color: GlassSystemColors.red,
                  onPressed: () {},
                ),
                GlassSwipeAction(
                  icon: CupertinoIcons.square_arrow_up_fill,
                  label: 'Share',
                  color: GlassSystemColors.blue,
                  onPressed: () {},
                ),
              ],
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16),
                  child: Row(
                    children: [
                      const Icon(CupertinoIcons.doc_text),
                      const SizedBox(width: 8),
                      Text('Item $i', style: const TextStyle(fontSize: 17)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dialog extends StatefulWidget {
  const _Dialog({required this.confirmation});

  final bool confirmation;

  @override
  State<_Dialog> createState() => _DialogState();
}

class _DialogState extends State<_Dialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.confirmation) {
        showGlassConfirmationDialog(
          context: context,
          title: 'Photo',
          actions: const [
            GlassDialogAction(label: 'Share'),
            GlassDialogAction(
              label: 'Delete',
              role: GlassButtonRole.destructive,
            ),
            GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
          ],
        );
      } else {
        showGlassAlert(
          context: context,
          title: 'Delete photo?',
          message: 'This photo will be deleted from all your devices.',
          actions: const [
            GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
            GlassDialogAction(
              label: 'Delete',
              role: GlassButtonRole.destructive,
            ),
          ],
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF808080), child: SizedBox.expand());
}

class _Popover extends StatelessWidget {
  const _Popover();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF808080),
    extendBodyBehindAppBar: true,
    appBar: GlassNavigationBar(actions: [_PopoverButton()]),
    body: const SizedBox.expand(),
  );
}

class _PopoverButton extends StatefulWidget {
  @override
  State<_PopoverButton> createState() => _PopoverButtonState();
}

class _PopoverButtonState extends State<_PopoverButton> {
  VoidCallback? _open;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _open?.call();
    });
  }

  @override
  Widget build(BuildContext context) => GlassPopoverAnchor(
    popoverBuilder: (_) => const Padding(
      padding: EdgeInsets.all(16),
      child: Text('Liquid Glass popover'),
    ),
    builder: (context, open) {
      _open = open;
      return GlassButton.icon(
        onPressed: open,
        icon: CupertinoIcons.info,
        semanticLabel: 'Info',
      );
    },
  );
}

class _Stepper extends StatefulWidget {
  const _Stepper();

  @override
  State<_Stepper> createState() => _StepperState();
}

class _StepperState extends State<_Stepper> {
  double _value = 3;

  Widget get _stepper => GlassStepper(
    value: _value,
    max: 10,
    onChanged: (v) => setState(() => _value = v),
  );

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          top: 150,
          height: 100,
          child: ColoredBox(color: Colors.black),
        ),
        _at(201.17, 100, _stepper),
        _at(201.17, 200, _dark(context, _stepper)),
      ],
    ),
  );
}

class _Picker extends StatefulWidget {
  const _Picker();

  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  int _choice = 1;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Stack(
      children: [
        _at(
          201,
          300,
          GlassPicker<int>(
            items: const [
              GlassPickerItem(value: 0, label: 'Day'),
              GlassPickerItem(value: 1, label: 'Week'),
              GlassPickerItem(value: 2, label: 'Month'),
            ],
            selected: _choice,
            onChanged: (v) => setState(() => _choice = v),
          ),
        ),
      ],
    ),
  );
}

class _DatePicker extends StatefulWidget {
  const _DatePicker();

  @override
  State<_DatePicker> createState() => _DatePickerState();
}

class _DatePickerState extends State<_DatePicker> {
  DateTime _date = DateTime(2026, 10, 6);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Stack(
      children: [
        _at(
          201,
          300,
          GlassDatePicker(
            value: _date,
            firstDate: DateTime(2020),
            lastDate: DateTime(2030),
            // SwiftUI's capture shows the simulator's region format.
            format: (d) => '${d.day} Oct ${d.year}',
            onChanged: (d) => setState(() => _date = d),
          ),
        ),
      ],
    ),
  );
}

class _SearchTab extends StatefulWidget {
  const _SearchTab();

  @override
  State<_SearchTab> createState() => _SearchTabState();
}

/// Keeps the selection, as SwiftUI's `TabView` does.
class _SearchTabState extends State<_SearchTab> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => GlassScaffold(
    backgroundColor: Colors.white,
    tabBar: GlassTabBar(
      items: [
        GlassTabBarItem.symbol(
          'house.fill',
          fallback: CupertinoIcons.house_fill,
          label: 'Home',
        ),
        GlassTabBarItem.symbol(
          'music.note',
          fallback: CupertinoIcons.music_note,
          label: 'Music',
        ),
        GlassTabBarItem.symbol(
          'gearshape.fill',
          fallback: CupertinoIcons.gear_solid,
          label: 'Settings',
        ),
      ],
      selectedIndex: _tab,
      onSelected: (i) => setState(() => _tab = i),
      mode: twinBarMode(context),
      labelMaxTextScale: twinLabelMaxTextScale,
      onSearch: () {},
    ),
    body: const SizedBox.expand(),
  );
}

/// `-controls swipeone(dark)`: 110-pt rows (title, subtitle, three grey
/// capsules) with one trailing destructive Delete. The list starts at 62,
/// as SwiftUI's plain List; row 1 spans y 172–282.
class _SwipeOne extends StatelessWidget {
  const _SwipeOne({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : Colors.black;
    final secondary = dark ? const Color(0x99EBEBF5) : const Color(0x993C3C43);
    final scaffold = Scaffold(
      backgroundColor: dark ? Colors.black : Colors.white,
      body: ListView(
        padding: const EdgeInsets.only(top: 62),
        children: [
          for (var i = 0; i < 8; i++)
            GlassSwipeActions(
              key: ValueKey(i),
              trailing: [
                GlassSwipeAction(
                  icon: CupertinoIcons.trash,
                  label: 'Delete',
                  destructive: true,
                  color: GlassSystemColors.red,
                  onPressed: () {},
                ),
              ],
              child: SizedBox(
                height: 110,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 22,
                        child: Text(
                          'Session $i',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        height: 20,
                        child: Text(
                          '2 days ago · iPhone',
                          style: TextStyle(fontSize: 15, color: secondary),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (final t in const ['Open', 'Share', 'Copy']) ...[
                            Container(
                              width: 72,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: ShapeDecoration(
                                shape: const StadiumBorder(),
                                color: const Color(0xFF8E8E93)
                                    .withValues(alpha: 0.25),
                              ),
                              child: Text(
                                t,
                                style: TextStyle(fontSize: 13, color: fg),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    return dark ? _dark(context, scaffold) : scaffold;
  }
}
