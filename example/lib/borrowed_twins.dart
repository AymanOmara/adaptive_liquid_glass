import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Twins of the SwiftUI references for the components added in
/// feat/borrow-lgw (`ios/Runner/ControlScenes.swift`, same layout), for
/// `tool/reference/side_by_side.sh`. Null when [scene] is not one of them.
Widget? borrowedTwin(String scene) => switch (scene) {
  'textfield' => const _TextFields(),
  'list' => const _List(),
  'progress' => const _Progress(),
  'pagecontrol' => const _PageControl(),
  'actionsheet' => const _ActionSheet(),
  'badge' => const _Badge(),
  'badgemore' => const _Badge(more: true),
  'tabbar' => const _TabBar(photo: false, dark: false),
  'tabbarminimize' => const _TabBar(photo: false, dark: false, minimize: true),
  'tabbarsidebar' => const _TabBar(photo: false, dark: false, sidebar: true),
  'tabbarphoto' => const _TabBar(photo: true, dark: false),
  'tabbardark' => const _TabBar(photo: false, dark: true),
  'tabbarphotodark' => const _TabBar(photo: true, dark: true),
  'tabbargreys' => const _TabBar(photo: false, dark: false, greys: true),
  'tabbargreysdark' => const _TabBar(photo: false, dark: true, greys: true),
  'tabbarlowgreys' => const _TabBar(
    photo: false,
    dark: false,
    greys: true,
    low: true,
  ),
  'tabbarlowgreysdark' => const _TabBar(
    photo: false,
    dark: true,
    greys: true,
    low: true,
  ),
  'accessorytext' => const _AccessoryText(accessory: true),
  'tabbartext' => const _AccessoryText(accessory: false),
  'lensreach' => const _LensReach(),
  'navbarphoto' => const _NavBarPhoto(dark: false),
  'navbarphotodark' => const _NavBarPhoto(dark: true),
  'navbarlone' => const _NavBarPhoto(dark: false, lone: true),
  'navbarpills' => const _NavBarPills(dark: false),
  'navbarpillsdark' => const _NavBarPills(dark: true),
  'navbarpillsflat' => const _NavBarPills(dark: false, flat: true),
  'navbarpillsflatdark' => const _NavBarPills(dark: true, flat: true),
  _ => null,
};

/// The tab bar's path for `-mode native|shader`: the bar keeps to shader
/// glass on iOS 26 unless asked, so the twin asks; null under `auto`.
GlassRenderMode? twinBarMode(BuildContext context) =>
    switch (LiquidGlassTheme.of(context).defaultMode) {
      GlassRenderMode.auto => null,
      final mode => mode,
    };

/// `-mode custom`: native glass, but the tab bar twins keep the Flutter
/// renderer (a `labelMaxTextScale` leaves the stock native bar), so the
/// custom bar's native mode can be measured against the stock one.
bool twinCustomBar = false;

/// The custom bar's opt-out of the stock native bar, at no visual cost:
/// 1 is the bar's own text-scale cap.
double? get twinLabelMaxTextScale => twinCustomBar ? 1 : null;

/// [child] centred at ([x], [y]) in screen points.
Widget _at(double x, double y, Widget child) => Positioned(
  left: x - 201,
  top: y - 100,
  width: 402,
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

/// White page with a black band at y 300-460, [pair] centred at y 160 and,
/// in dark, at y 380.
Widget _lightAndDark(BuildContext context, Widget pair) => ColoredBox(
  color: Colors.white,
  child: Stack(
    children: [
      const Positioned(
        left: 0,
        right: 0,
        top: 300,
        height: 160,
        child: ColoredBox(color: Colors.black),
      ),
      _at(201, 160, pair),
      _at(201, 380, _dark(context, pair)),
    ],
  ),
);

class _TextFields extends StatelessWidget {
  const _TextFields();

  @override
  Widget build(BuildContext context) => _lightAndDark(
    context,
    SizedBox(
      width: 362,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GlassTextField(placeholder: 'Name'),
          const SizedBox(height: 24),
          GlassTextField.password(
            placeholder: 'Password',
            controller: TextEditingController(text: 'secret'),
          ),
        ],
      ),
    ),
  );
}

class _List extends StatefulWidget {
  const _List();

  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List> {
  bool _on = true;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
    child: ListView(
      // Puts the header where SwiftUI's List does (measured).
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10.67),
      children: [
        GlassListSection(
          header: const Text('Connections'),
          footer: const Text('Footer text'),
          children: [
            const GlassListTile(
              leading: Icon(CupertinoIcons.wifi),
              title: Text('Wi-Fi'),
              value: 'Home',
            ),
            GlassListTile(
              leading: const Icon(CupertinoIcons.gear),
              title: const Text('General'),
              chevron: true,
              onTap: () {},
            ),
            GlassListTile(
              leading: const Icon(CupertinoIcons.airplane),
              title: const Text('Airplane Mode'),
              trailing: GlassToggle(
                value: _on,
                onChanged: (v) => setState(() => _on = v),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Progress extends StatelessWidget {
  const _Progress();

  @override
  Widget build(BuildContext context) => _lightAndDark(
    context,
    const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 300, child: GlassProgressIndicator(value: 0.4)),
        SizedBox(height: 40),
        GlassProgressIndicator.circular(),
      ],
    ),
  );
}

class _PageControl extends StatefulWidget {
  const _PageControl();

  @override
  State<_PageControl> createState() => _PageControlState();
}

class _PageControlState extends State<_PageControl> {
  final _controller = PageController(initialPage: 1);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      PageView(
        controller: _controller,
        children: [
          for (var i = 0; i < 5; i++)
            ColoredBox(
              color: Color.from(
                alpha: 1,
                red: 0.85 - i * 0.05,
                green: 0.85 - i * 0.05,
                blue: 0.85 - i * 0.05,
              ),
            ),
        ],
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: MediaQuery.paddingOf(context).bottom + 12,
        child: Center(
          child: GlassPageControl(count: 5, controller: _controller),
        ),
      ),
    ],
  );
}

class _ActionSheet extends StatefulWidget {
  const _ActionSheet();

  @override
  State<_ActionSheet> createState() => _ActionSheetState();
}

class _ActionSheetState extends State<_ActionSheet> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      showGlassActionSheet(
        context: context,
        title: 'Delete photo?',
        message: 'This photo will be removed from all your devices.',
        actions: const [
          GlassDialogAction(label: 'Delete', role: GlassButtonRole.destructive),
          GlassDialogAction(label: 'Duplicate'),
        ],
        cancel: const GlassDialogAction(
          label: 'Cancel',
          role: GlassButtonRole.cancel,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Colors.white, child: SizedBox.expand());
}

/// `-controls badge`: Inbox with a count of 3. `badgemore`: an empty
/// badge, 42 and "New".
class _Badge extends StatefulWidget {
  const _Badge({this.more = false});

  final bool more;

  @override
  State<_Badge> createState() => _BadgeState();
}

/// Keeps the selection, as SwiftUI's `TabView` does.
class _BadgeState extends State<_Badge> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => GlassScaffold(
    backgroundColor: Colors.white,
    tabBar: GlassTabBar(
      items: [
        GlassTabBarItem(
          icon: CupertinoIcons.house_fill,
          label: 'Home',
          badge: widget.more ? '' : null,
        ),
        GlassTabBarItem(
          icon: CupertinoIcons.tray_fill,
          label: 'Inbox',
          badge: widget.more ? '42' : '3',
        ),
        GlassTabBarItem(
          icon: CupertinoIcons.gear,
          label: 'Settings',
          badge: widget.more ? 'New' : null,
        ),
      ],
      selectedIndex: _tab,
      onSelected: (i) => setState(() => _tab = i),
      mode: twinBarMode(context),
      labelMaxTextScale: twinLabelMaxTextScale,
    ),
    body: const SizedBox.expand(),
  );
}

/// `-controls tabbar` / `tabbarphoto` / `tabbardark` / `tabbarphotodark`:
/// Home, Music, Settings with Home selected, over a white (or, dark, black)
/// page or the full-screen `photo.png`.
class _TabBar extends StatefulWidget {
  const _TabBar({
    required this.photo,
    required this.dark,
    this.minimize = false,
    this.sidebar = false,
    this.greys = false,
    this.low = false,
  });

  final bool photo;

  /// `-controls tabbargreys(dark)`: 16 grey stripes, black to white, for
  /// the bar's tone response.
  final bool greys;

  /// `-controls tabbarlowgreys(dark)`: the stripes run 120 down to 0 in
  /// steps of 8 instead (the dark end under the bar's unselected tabs).
  final bool low;
  final bool dark;

  /// `-controls tabbarminimize`: `.onScrollDown` over 60 rows of 44 pt.
  final bool minimize;

  /// `-controls tabbarsidebar`: `.sidebarAdaptable` (run on an iPad).
  final bool sidebar;

  @override
  State<_TabBar> createState() => _TabBarState();
}

/// Keeps the selection, as SwiftUI's `TabView` does, so a recorded drag
/// ends on the same tab in both.
class _TabBarState extends State<_TabBar> {
  int _tab = 0;

  int _grey(int i) => widget.low ? (15 - i) * 8 : i * 17;

  @override
  Widget build(BuildContext context) {
    final scaffold = GlassScaffold(
      backgroundColor: widget.dark ? Colors.black : Colors.white,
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
        minimizeBehavior: widget.minimize
            ? GlassTabBarMinimizeBehavior.onScrollDown
            : GlassTabBarMinimizeBehavior.automatic,
        style: widget.sidebar
            ? GlassTabBarStyle.sidebarAdaptable
            : GlassTabBarStyle.automatic,
      ),
      body: widget.minimize
          ? ListView(
              children: [
                for (var i = 0; i < 60; i++)
                  SizedBox(
                    height: 44,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(start: 20),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          'Row $i',
                          style: const TextStyle(
                            fontSize: 17,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            )
          : widget.greys
          ? Row(
              children: [
                for (var i = 0; i < 16; i++)
                  Expanded(
                    child: ColoredBox(
                      color: Color.fromARGB(255, _grey(i), _grey(i), _grey(i)),
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            )
          : widget.photo
          ? Image.asset(
              'assets/backgrounds/photo.png',
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            )
          : const SizedBox.expand(),
    );
    return widget.dark ? _dark(context, scaffold) : scaffold;
  }
}

/// `-controls accessorytext`: dark, the accessory and the tab bar over rows
/// of white text, one every 34 pt from the top; `tabbartext` without the
/// accessory.
class _AccessoryText extends StatefulWidget {
  const _AccessoryText({required this.accessory});

  final bool accessory;

  @override
  State<_AccessoryText> createState() => _AccessoryTextState();
}

class _AccessoryTextState extends State<_AccessoryText> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => _dark(
    context,
    GlassScaffold(
      backgroundColor: Colors.black,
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
      bottomAccessory: !widget.accessory
          ? null
          : const GlassBottomAccessory(
              child: Row(
                children: [
                  Icon(CupertinoIcons.music_note),
                  SizedBox(width: 8),
                  Text('Now Playing'),
                  Spacer(),
                  Icon(CupertinoIcons.play_fill),
                ],
              ),
            ),
      // SwiftUI lays the page 7.3 pt lower under the accessory, and its rows
      // 0.83 pt higher without one (measured).
      body: Transform.translate(
        offset: Offset(0, widget.accessory ? 0 : -0.83),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: 20,
            top: widget.accessory ? 7.3 : 0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 25; i++)
                const SizedBox(
                  height: 34,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    // SF Pro Display, spaced to the SwiftUI page's
                    // `.system(size: 22)` (its 22 pt optical size is wider).
                    child: Text(
                      'Day Week Month Day Week',
                      style: TextStyle(
                        fontFamily: 'CupertinoSystemDisplay',
                        fontSize: 22,
                        letterSpacing: 0.33,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// `-controls lensreach`: dark, the tab bar over a black page with a hue
/// ramp from y 789 (hue 0) up to y 681 (hue 0.75), in screen coordinates.
class _LensReach extends StatefulWidget {
  const _LensReach();

  @override
  State<_LensReach> createState() => _LensReachState();
}

class _LensReachState extends State<_LensReach> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => _dark(
    context,
    GlassScaffold(
      backgroundColor: Colors.black,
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
      body: const CustomPaint(painter: _HueRamp(), size: Size.infinite),
    ),
  );
}

class _HueRamp extends CustomPainter {
  const _HueRamp();

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 216; i++) {
      final y = 789.0 - (i + 1) * 0.5;
      canvas.drawRect(
        Rect.fromLTWH(0, y, size.width, 0.5),
        Paint()
          ..color = HSVColor.fromAHSV(1, i / 216 * 0.75 * 360, 1, 1).toColor(),
      );
    }
  }

  @override
  bool shouldRepaint(_HueRamp old) => false;
}

/// `-controls navbarphoto(dark)`: an inline "Inbox" bar with a leading
/// sidebar button and the trailing compose/ellipsis capsule over the
/// full-screen `photo.png`.
class _NavBarPhoto extends StatelessWidget {
  const _NavBarPhoto({required this.dark, this.lone = false});

  final bool dark;

  /// `navbarlone`: no leading item and a lone trailing ellipsis.
  final bool lone;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassNavigationBar(
        title: const Text('Inbox'),
        leading: lone
            ? null
            : GlassButton.icon(
                onPressed: () {},
                icon: CupertinoIcons.sidebar_left,
              ),
        actions: [
          if (!lone)
            GlassButton.icon(
              onPressed: () {},
              icon: CupertinoIcons.square_pencil,
            ),
          GlassButton.icon(onPressed: () {}, icon: CupertinoIcons.ellipsis),
        ],
      ),
      body: const _Photo(),
    );
    return dark ? _dark(context, scaffold) : scaffold;
  }
}

/// `photo.png` filling the screen, as the SwiftUI references.
class _Photo extends StatelessWidget {
  const _Photo();

  @override
  Widget build(BuildContext context) => SizedBox.expand(
    child: Image.asset(
      'assets/backgrounds/photo.png',
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
    ),
  );
}

/// `-controls navbarpills(dark)`: a compose/ellipsis group, a spacer, a
/// lone share pill, a spacer and a bare avatar item over `photo.png`.
class _NavBarPills extends StatelessWidget {
  const _NavBarPills({required this.dark, this.flat = false});

  final bool dark;

  /// A flat mid-grey page instead of the photo, to read the capsules' tone.
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      extendBodyBehindAppBar: true,
      appBar: GlassNavigationBar(
        title: const Text('Inbox'),
        actions: [
          GlassButton.icon(
            onPressed: () {},
            icon: CupertinoIcons.square_pencil,
          ),
          GlassButton.icon(onPressed: () {}, icon: CupertinoIcons.ellipsis),
          const GlassToolbarSpacer(),
          GlassButton.icon(onPressed: () {}, icon: CupertinoIcons.share),
          const GlassToolbarSpacer(),
          GlassBarItem(
            sharedBackground: false,
            child: GlassButton.icon(
              onPressed: () {},
              icon: CupertinoIcons.person_crop_circle_fill,
              style: GlassButtonStyle.plain,
            ),
          ),
        ],
      ),
      backgroundColor: flat ? const Color(0xFF808080) : null,
      body: flat ? const SizedBox.expand() : const _Photo(),
    );
    return dark ? _dark(context, scaffold) : scaffold;
  }
}
