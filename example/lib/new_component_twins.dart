import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Twins of the SwiftUI references for the newer components
/// (`ios/Runner/NewComponentScenes.swift`, same layout), for
/// `tool/reference/side_by_side.sh`. Null when [scene] is not one of them.
Widget? newComponentTwin(String scene) => switch (scene) {
  'disclosure' => const _Disclosure(),
  'emptystate' => const _EmptyState(),
  'emptystate2' => const _EmptyStateSwap(),
  'fullscreencover' => const _FullScreenCover(),
  'covertiming' => const _CoverTiming(),
  'gauge' => const _Gauge(),
  'refreshmotion' => const _RefreshMotion(),
  'refreshmotiondark' => const _RefreshMotion(dark: true),
  'searchmotion' => const _SearchMotion(),
  'colorrow' || 'colorrowdark' => const _ColorRow(),
  'contextmenuuikitmotion' || 'contextmenuuikit' => const _ContextMenuMotion(),
  'contextmenuuikitleft' => const _ContextMenuMotion(cx: 110),
  'contextmenuuikitright' => const _ContextMenuMotion(cx: 330),
  'contextmenuuikitlow' => const _ContextMenuMotion(cy: 682),
  'contextmenuuikitbottom' => const _ContextMenuMotion(cy: 802),
  'contextmenuuikittop' => const _ContextMenuMotion(cy: 82),
  'contextmenuuikittall' => const _ContextMenuMotion(
    cy: 422,
    size: Size(200, 600),
  ),
  'contextmenuuikitwhite' => const _ContextMenuMotion(white: true),
  'contextmenuuikitwide' => const _ContextMenuMotion(
    size: Size(360, 80),
    white: true,
  ),
  'contextmenusections' => const _ContextMenuSections(),
  'menusections' || 'menusectionsdark' => const _MenuSections(),
  'menusections2' => const _MenuSections(second: true),
  'palettemenu' => const _PaletteMenu(),
  'palettemenudark' => const _PaletteMenu(dark: true),
  'tips' || 'tipsdark' => const _Tips(),
  'tippopover' || 'tippopoverdark' => const _TipPopover(),
  _ => null,
};

/// UIKitContextMenuReference: a white card of [size] centred at ([cx],
/// [cy]) on screen, on mid grey (or [white]), its
/// context menu opened by a long press.
class _ContextMenuMotion extends StatelessWidget {
  const _ContextMenuMotion({
    this.cx = 201,
    this.cy = 362,
    this.size = const Size(200, 120),
    this.white = false,
  });

  final double cx, cy;
  final Size size;
  final bool white;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: white ? Colors.white : const Color(0xFF808080),
    child: Stack(
      children: [
        Positioned(
          left: cx - size.width / 2,
          top: cy - size.height / 2,
          child: GlassContextMenu(
            items: [
              GlassMenuItem(
                label: 'Copy',
                icon: CupertinoIcons.doc_on_doc,
                onSelected: _noop,
              ),
              GlassMenuItem(
                label: 'Share',
                icon: CupertinoIcons.share,
                onSelected: _noop,
              ),
              GlassMenuItem(
                label: 'Delete',
                icon: CupertinoIcons.trash,
                destructive: true,
                onSelected: _noop,
              ),
            ],
            child: Container(
              width: size.width,
              height: size.height,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Long-press me',
                style: TextStyle(color: Colors.black, fontSize: 17),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// MenuSectionsReference: a sectioned menu in the trailing bar slot.
class _MenuSections extends StatelessWidget {
  const _MenuSections({this.second = false});

  final bool second;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF808080),
    extendBodyBehindAppBar: true,
    appBar: GlassNavigationBar(
      actions: [
        GlassMenuButton(
          items: second
              ? [
                  const GlassMenuItem.section(
                    title: 'Edit',
                    items: [
                      GlassMenuItem(
                        label: 'Copy',
                        icon: CupertinoIcons.doc_on_doc,
                        onSelected: _noop,
                      ),
                      GlassMenuItem(label: 'Paste', onSelected: _noop),
                    ],
                  ),
                  const GlassMenuItem.section(
                    title: 'Arrange',
                    items: [
                      GlassMenuItem(label: 'Name', onSelected: _noop),
                      GlassMenuItem(label: 'Date', onSelected: _noop),
                    ],
                  ),
                ]
              : [
                  const GlassMenuItem.section(
                    title: 'Edit',
                    items: [
                      GlassMenuItem(
                        label: 'Copy',
                        icon: CupertinoIcons.doc_on_doc,
                        onSelected: _noop,
                      ),
                      GlassMenuItem(
                        label: 'Duplicate',
                        icon: CupertinoIcons.plus_square_on_square,
                        onSelected: _noop,
                      ),
                    ],
                  ),
                  const GlassMenuItem.section(
                    items: [
                      GlassMenuItem.submenu(
                        label: 'Sort By',
                        icon: CupertinoIcons.arrow_up_arrow_down,
                        items: [
                          GlassMenuItem(label: 'Name', onSelected: _noop),
                          GlassMenuItem(label: 'Date', onSelected: _noop),
                          GlassMenuItem(label: 'Size', onSelected: _noop),
                        ],
                      ),
                      GlassMenuItem(
                        label: 'Share',
                        icon: CupertinoIcons.square_arrow_up,
                        onSelected: _noop,
                      ),
                    ],
                  ),
                  const GlassMenuItem(
                    label: 'Delete',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onSelected: _noop,
                  ),
                ],
        ),
      ],
    ),
    body: const SizedBox.expand(),
  );
}

/// ContextMenuReference(sections:): a 200 x 120 white card centred at
/// (201, 300) on mid grey; its sectioned context menu opens on a long press.
class _ContextMenuSections extends StatelessWidget {
  const _ContextMenuSections();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFF808080),
    child: Stack(
      children: [
        Positioned(
          left: 101,
          top: 240,
          child: GlassContextMenu(
            items: const [
              GlassMenuItem(
                label: 'Copy',
                icon: CupertinoIcons.doc_on_doc,
                onSelected: _noop,
              ),
              GlassMenuItem.section(
                title: 'Sort By',
                items: [
                  GlassMenuItem(label: 'Name', onSelected: _noop),
                  GlassMenuItem(label: 'Date', onSelected: _noop),
                ],
              ),
              GlassMenuItem.section(
                items: [
                  GlassMenuItem.submenu(
                    label: 'Share',
                    icon: CupertinoIcons.square_arrow_up,
                    items: [
                      GlassMenuItem(
                        label: 'Mail',
                        icon: CupertinoIcons.mail,
                        onSelected: _noop,
                      ),
                      GlassMenuItem(
                        label: 'Messages',
                        icon: CupertinoIcons.chat_bubble,
                        onSelected: _noop,
                      ),
                    ],
                  ),
                  GlassMenuItem(
                    label: 'Delete',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onSelected: _noop,
                  ),
                ],
              ),
            ],
            child: Container(
              width: 200,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Long-press me',
                style: TextStyle(color: Colors.black, fontSize: 17),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The buttons' no-op, as the SwiftUI scene's empty `Button` actions.
void _noop() {}

/// [child] centred at ([x], [y]) in screen points.
Widget _at(double x, double y, Widget child) => Positioned(
  left: x - 201,
  top: y - 200,
  width: 402,
  height: 400,
  child: Center(child: child),
);

class _Disclosure extends StatelessWidget {
  const _Disclosure();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
    child: ListView(
      // Puts the header where SwiftUI's List does (measured).
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10.67),
      children: const [
        GlassListSection(
          header: Text('Settings'),
          footer: Text('Footer text'),
          children: [
            GlassDisclosureGroup(
              leading: Icon(CupertinoIcons.gear),
              label: Text('Advanced'),
              initiallyExpanded: true,
              children: [
                GlassListTile(title: Text('Proxy'), value: 'Off'),
                GlassListTile(title: Text('DNS'), value: 'Automatic'),
              ],
            ),
            GlassDisclosureGroup(
              label: Text('Network'),
              children: [GlassListTile(title: Text('Wi-Fi'))],
            ),
          ],
        ),
      ],
    ),
  );
}

/// The "No Mail" empty state in the top 437 pt band, the search empty state
/// for "kiwi" in the bottom one, over white, ignoring the safe area.
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Column(
      children: [
        const Expanded(
          child: Center(
            child: GlassEmptyState(
              icon: Icon(CupertinoIcons.tray),
              title: Text('No Mail'),
              description: Text('New messages you receive will appear here.'),
              actions: [GlassButton(onPressed: _noop, child: Text('Refresh'))],
            ),
          ),
        ),
        Expanded(
          child: Center(child: GlassEmptyState.search(query: 'kiwi')),
        ),
      ],
    ),
  );
}

/// The search empty state for "kiwi" in the top 437 pt band, "No Mail"
/// without actions in the bottom one, over white.
class _EmptyStateSwap extends StatelessWidget {
  const _EmptyStateSwap();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Column(
      children: [
        Expanded(
          child: Center(child: GlassEmptyState.search(query: 'kiwi')),
        ),
        const Expanded(
          child: Center(
            child: GlassEmptyState(
              icon: Icon(CupertinoIcons.tray),
              title: Text('No Mail'),
              description: Text('New messages you receive will appear here.'),
            ),
          ),
        ),
      ],
    ),
  );
}

/// A white "Home" page that, 0.3 s after launch, presents the full-screen
/// cover: a Done glass button top-trailing and a bold large "Cover" title
/// centred.
class _FullScreenCover extends StatefulWidget {
  const _FullScreenCover();

  @override
  State<_FullScreenCover> createState() => _FullScreenCoverState();
}

class _FullScreenCoverState extends State<_FullScreenCover> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      showGlassFullScreenCover<void>(
        context: context,
        builder: (context) => Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Spacer(),
                  GlassButton(onPressed: _noop, child: const Text('Done')),
                ],
              ),
            ),
            const Spacer(),
            const Text(
              'Cover',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Colors.white,
    child: SizedBox.expand(child: Center(child: Text('Home'))),
  );
}

/// A white page presenting a solid blue cover 1 s after launch and
/// dismissing it 2.5 s later, for recording the motion.
class _CoverTiming extends StatefulWidget {
  const _CoverTiming();

  @override
  State<_CoverTiming> createState() => _CoverTimingState();
}

class _CoverTimingState extends State<_CoverTiming> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 1), () {
      if (!mounted) return;
      final cover = showGlassFullScreenCover<void>(
        context: context,
        backgroundColor: CupertinoColors.systemBlue,
        builder: (context) => const SizedBox.expand(),
      );
      Future<void>.delayed(const Duration(milliseconds: 2500), cover.dismiss);
    });
  }

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Colors.white, child: SizedBox.expand());
}

/// The linear battery gauge above the temp and battery rings, the column
/// centred at 201, 300, over white, ignoring the safe area.
class _Gauge extends StatelessWidget {
  const _Gauge();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.white,
    child: Stack(
      children: [
        _at(
          201,
          300,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 300,
                child: GlassGauge(
                  value: 0.62,
                  label: Text('Battery'),
                  currentValueLabel: Text('62%'),
                  minimumValueLabel: Text('0'),
                  maximumValueLabel: Text('100'),
                ),
              ),
              const SizedBox(height: 48),
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GlassGauge(
                    value: 21,
                    min: 0,
                    max: 40,
                    style: GlassGaugeStyle.accessoryCircular,
                    label: Text('Temp'),
                    currentValueLabel: Text('21'),
                    minimumValueLabel: Text('0'),
                    maximumValueLabel: Text('40'),
                    tint: GlassSystemColors.orange,
                  ),
                  SizedBox(width: 48),
                  GlassGauge(
                    value: 0.62,
                    style: GlassGaugeStyle.accessoryCircularCapacity,
                    label: Text('Battery'),
                    currentValueLabel: Text('62'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// A plain list of 30 rows under a [GlassRefresh] whose action takes 1 s
/// (3 s in [dark] mode, so the spinner can be sampled), for recording the
/// pull, hold and snap-back.
class _RefreshMotion extends StatelessWidget {
  const _RefreshMotion({this.dark = false});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final list = ColoredBox(
      color: dark ? Colors.black : Colors.white,
      child: GlassRefresh(
        onRefresh: () => Future<void>.delayed(Duration(seconds: dark ? 3 : 1)),
        child: ListView(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          children: [
            for (var i = 0; i < 30; i++) GlassListTile(title: Text('Row $i')),
          ],
        ),
      ),
    );
    if (!dark) return list;
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(platformBrightness: Brightness.dark),
      child: CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: list,
        ),
      ),
    );
  }
}

/// `-controls searchmotion`'s twin: a bottom [GlassSearchable] over an
/// empty grouped background; tap the field, then its close button, to
/// record the close button's reveal and hide.
class _SearchMotion extends StatelessWidget {
  const _SearchMotion();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
    child: const GlassSearchable(child: SizedBox.expand()),
  );
}

/// `-controls colorrow`'s twin: a grouped list with one colour row (red);
/// tap its swatch to open the sheet.
class _ColorRow extends StatefulWidget {
  const _ColorRow();

  @override
  State<_ColorRow> createState() => _ColorRowState();
}

class _ColorRowState extends State<_ColorRow> {
  Color _colour = const Color(0xFFFF383C);

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
    child: ListView(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 10.67),
      children: [
        GlassListSection(
          children: [
            GlassColorPicker(
              label: const Text('Colour'),
              value: _colour,
              onChanged: (c) => setState(() => _colour = c),
            ),
          ],
        ),
      ],
    ),
  );
}

/// TipsReference: two inline tips, 16 pt from the sides, from y 100,
/// 40 apart, over the system background.
class _Tips extends StatelessWidget {
  const _Tips();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoDynamicColor.resolve(
      CupertinoColors.systemBackground,
      context,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 100, 16, 0),
      child: Column(
        children: [
          GlassTipView(
            tip: GlassTip(
              title: const Text('Save as a Favorite'),
              message: const Text(
                'Your favorite places always appear at the top of the list.',
              ),
              image: const Icon(CupertinoIcons.star),
              actions: const [
                GlassTipAction(label: 'Learn More', onPressed: _noop),
                GlassTipAction(label: 'Not Now', onPressed: _noop),
              ],
            ),
          ),
          const SizedBox(height: 40),
          const GlassTipView(
            tip: GlassTip(
              title: Text('Swipe to Delete'),
              message: Text('Swipe left on a row to remove it.'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// TipPopoverReference: a 44 pt filter glyph centred at (201, 300) with a
/// popover tip.
class _TipPopover extends StatelessWidget {
  const _TipPopover();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: CupertinoDynamicColor.resolve(
      CupertinoColors.systemBackground,
      context,
    ),
    child: Stack(
      children: [
        Positioned(
          left: 201 - 22,
          top: 300 - 22,
          child: GlassPopoverTip(
            tip: const GlassTip(
              title: Text('Add a Filter'),
              message: Text('Narrow the list down to what matters.'),
              image: Icon(CupertinoIcons.line_horizontal_3_decrease_circle),
            ),
            child: SizedBox.square(
              dimension: 44,
              child: Icon(
                CupertinoIcons.line_horizontal_3_decrease_circle,
                size: 28,
                color: CupertinoDynamicColor.resolve(
                  CupertinoColors.systemBlue,
                  context,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// PaletteMenuReference(symbols: false): a menu button centred at
/// (201, 300) whose menu holds a five-colour palette titled "Flag" (Orange
/// chosen), "Mark as Read" and "Delete". White page, black in dark.
class _PaletteMenu extends StatelessWidget {
  const _PaletteMenu({this.dark = false});

  final bool dark;

  static const _flags = [
    ('Red', CupertinoColors.systemRed),
    ('Orange', CupertinoColors.systemOrange),
    ('Yellow', CupertinoColors.systemYellow),
    ('Green', CupertinoColors.systemGreen),
    ('Blue', CupertinoColors.systemBlue),
  ];

  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(platformBrightness: dark ? Brightness.dark : Brightness.light),
    child: CupertinoTheme(
      data: CupertinoThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
      ),
      child: ColoredBox(
        color: dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
        child: Stack(
          children: [
            Positioned(
              left: 201 - 22,
              top: 300 - 22,
              child: GlassMenuButton(
                icon: CupertinoIcons.flag_fill,
                semanticLabel: 'Flag',
                // Center the wide palette menu on this deliberately
                // near-edge opener, as UIKit does for a palette row.
                placement: GlassMenuPlacement.centred,
                items: [
                  GlassMenuItem.picker(
                    title: 'Flag',
                    style: GlassPickerStyle.palette,
                    items: [
                      for (var i = 0; i < _flags.length; i++)
                        GlassMenuItem(
                          label: _flags[i].$1,
                          color: _flags[i].$2,
                          checked: i == 1,
                          onSelected: _noop,
                        ),
                    ],
                  ),
                  const GlassMenuItem(
                    label: 'Mark as Read',
                    icon: CupertinoIcons.envelope_open,
                    onSelected: _noop,
                  ),
                  const GlassMenuItem(
                    label: 'Delete',
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onSelected: _noop,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
