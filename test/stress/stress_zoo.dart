/// The components, page shells and presentations the stress test mixes.
library;

import 'dart:async';

import 'package:adaptive_liquid_glass/adaptive_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

/// One component on a page and the parameters a step may change.
class Part {
  /// Creates a part drawing [kind] with variant [v].
  Part(this.id, this.kind, this.v);

  /// Identity, used as the widget's key.
  final int id;

  /// Which of [partKinds] it draws.
  final String kind;

  /// Picks labels, styles and optional arguments.
  int v;

  /// Whether callbacks are set.
  bool enabled = true;

  /// The on/off value.
  bool on = false;

  /// The selected item, one of [items].
  int sel = 0;

  /// The slider and progress value.
  double value = .4;

  /// The items of components that hold several.
  List<int> items = [0, 1, 2];

  /// The colour picker's value.
  Color color = const Color(0xFF3366CC);

  /// The date pickers' value.
  DateTime date = DateTime(2026, 5, 14, 9, 30);

  /// The date pickers' days.
  Set<DateTime> days = {DateTime(2026, 5, 14)};

  /// [sel] when it still exists, as an app would keep it.
  int get validSel => items.contains(sel) ? sel : items.first;
}

/// Rebuilds the host after changing a part.
typedef SetPart = void Function(VoidCallback change);

const _icons = [
  CupertinoIcons.star,
  CupertinoIcons.heart,
  CupertinoIcons.trash,
  CupertinoIcons.share,
  CupertinoIcons.folder,
];

/// An icon for [i].
IconData icon(int i) => _icons[i % _icons.length];

const _labels = [
  'Go',
  'Favourites',
  'مرحبا بالعالم',
  'A rather long label that needs more room than it has',
  '1',
  'Straßenbahnhaltestelle',
];

/// A label for [i].
String label(int i) => _labels[i % _labels.length];

T _pick<T>(List<T> values, int i) => values[i % values.length];

/// The dates pickers may select from.
final first = DateTime(2020), last = DateTime(2030, 12, 31);

/// Menu items covering every kind.
List<GlassMenuItem> menuItems(Part p, SetPart set) => [
  for (final i in p.items)
    GlassMenuItem(
      label: label(p.v + i),
      icon: i.isEven ? icon(i) : null,
      checked: p.v % 3 == 0 ? i == p.sel : null,
      destructive: i == 2,
      onSelected: i == 3 ? null : () => set(() => p.sel = i),
    ),
  if (p.v.isEven)
    GlassMenuItem.section(
      title: p.v % 4 == 0 ? 'Section' : null,
      items: [
        GlassMenuItem(label: 'One', onSelected: () => set(() => p.on = !p.on)),
        GlassMenuItem.submenu(
          label: 'More',
          icon: icon(2),
          items: [
            GlassMenuItem(label: 'Deep', onSelected: () {}),
            GlassMenuItem.submenu(
              label: 'Deeper',
              items: [GlassMenuItem(label: 'Deepest', onSelected: () {})],
            ),
          ],
        ),
      ],
    ),
  if (p.v % 3 == 1)
    GlassMenuItem.picker(
      title: 'Sort',
      style: _pick(GlassPickerStyle.values, p.v),
      items: [
        for (final i in p.items)
          GlassMenuItem(
            label: label(i),
            icon: icon(i),
            checked: i == p.sel,
            onSelected: () => set(() => p.sel = i),
          ),
      ],
    ),
];

GlassTip _tip(Part p, SetPart set) => GlassTip(
  title: Text(label(p.v)),
  message: p.v.isEven ? Text(label(p.v + 1)) : null,
  image: p.v % 3 == 0 ? Icon(icon(p.v)) : null,
  actions: [
    if (p.v % 4 < 2)
      GlassTipAction(label: 'Learn', onPressed: () => set(() => p.on = true)),
  ],
);

/// Builders for every component that fits in a list row.
final Map<String, Widget Function(BuildContext, Part, SetPart)> partKinds = {
  'button': (c, p, set) => GlassButton(
    onPressed: p.enabled ? () => set(() => p.on = !p.on) : null,
    style: _pick(GlassButtonStyle.values, p.v),
    shape: _pick(GlassButtonShape.values, p.v ~/ 6),
    size: p.v.isEven ? _pick(GlassControlSize.values, p.v ~/ 2) : null,
    role: _pick(GlassButtonRole.values, p.v ~/ 5),
    loading: p.v % 7 == 0 && p.on,
    onLoadingPressed: p.v % 14 == 0 ? () => set(() => p.on = false) : null,
    child: Text(label(p.v)),
  ),
  'iconButton': (c, p, set) => GlassButton.icon(
    onPressed: p.enabled ? () => set(() => p.on = !p.on) : null,
    icon: icon(p.on ? 0 : 1),
    label: p.v.isEven ? Text(label(p.v)) : null,
    semanticLabel: 'Icon',
    loading: p.v % 5 == 0 && p.on,
    loadingValue: p.v % 10 == 0 ? p.value : null,
    size: _pick(GlassControlSize.values, p.v),
    style: _pick(GlassButtonStyle.values, p.v ~/ 2),
  ),
  'chips': (c, p, set) => Wrap(
    spacing: 8,
    children: [
      for (final i in p.items)
        GlassChip(
          key: ValueKey(i),
          label: label(p.v + i),
          subtitle: p.v % 4 == 0 ? 'sub' : null,
          icon: i.isEven ? icon(i) : null,
          selected: p.sel == i,
          onSelected: p.enabled ? (_) => set(() => p.sel = i) : null,
          onDeleted: p.v % 3 == 0 && p.items.length > 1
              ? () => set(() => p.items = [...p.items]..remove(i))
              : null,
        ),
    ],
  ),
  'colorPicker': (c, p, set) => GlassColorPicker(
    value: p.color,
    onChanged: p.enabled ? (v) => set(() => p.color = v) : null,
    label: Text(label(p.v)),
    supportsOpacity: p.v.isEven,
  ),
  'contextMenu': (c, p, set) => GlassContextMenu(
    items: menuItems(p, set),
    child: Container(
      width: 160,
      height: 60,
      color: Colors.orange,
      child: const Text('Hold', overflow: TextOverflow.clip),
    ),
  ),
  'controlGroup': (c, p, set) => p.v.isEven
      ? GlassControlGroup(
          dividers: p.v % 4 == 0,
          children: [
            for (final i in p.items)
              GlassButton.icon(
                key: ValueKey(i),
                onPressed: p.enabled ? () => set(() => p.sel = i) : null,
                icon: icon(i),
                semanticLabel: 'c$i',
              ),
          ],
        )
      : GlassControlGroup.menu(items: menuItems(p, set)),
  'slider': (c, p, set) => GlassSlider(
    value: p.value,
    onChanged: p.enabled ? (v) => set(() => p.value = v) : null,
    divisions: p.v % 3 == 0 ? 5 : null,
    label: p.v.isEven ? 'Volume' : null,
  ),
  'compactSlider': (c, p, set) => SizedBox(
    width: 160,
    child: GlassSlider.compact(
      value: p.value,
      onChanged: p.enabled ? (v) => set(() => p.value = v) : null,
    ),
  ),
  'verticalSlider': (c, p, set) => SizedBox(
    height: 160,
    child: GlassSlider(
      axis: Axis.vertical,
      value: p.value,
      onChanged: p.enabled ? (v) => set(() => p.value = v) : null,
    ),
  ),
  'rangeSlider': (c, p, set) => GlassRangeSlider(
    values: RangeValues(p.value / 2, (1 + p.value) / 2),
    divisions: p.v % 3 == 0 ? 8 : null,
    onChanged: p.enabled
        ? (v) => set(() => p.value = (v.start * 2).clamp(0, 1))
        : null,
  ),
  'segmented': (c, p, set) => GlassSegmentedControl<int>(
    segments: [
      for (final i in p.items)
        GlassSegment(value: i, label: Text(p.v.isEven ? '$i' : label(i))),
    ],
    selected: p.validSel,
    onChanged: p.enabled ? (v) => set(() => p.sel = v) : null,
  ),
  'toggle': (c, p, set) => GlassToggle(
    value: p.on,
    onChanged: p.enabled ? (v) => set(() => p.on = v) : null,
  ),
  'toggleButton': (c, p, set) => GlassToggleButton(
    value: p.on,
    label: p.v % 3 == 0 ? null : label(p.v),
    icon: icon(p.v),
    semanticLabel: 'Toggle',
    onChanged: p.enabled ? (v) => set(() => p.on = v) : null,
  ),
  'stepper': (c, p, set) => GlassStepper(
    value: (p.value * 10).roundToDouble(),
    max: 10,
    onChanged: p.enabled ? (v) => set(() => p.value = v / 10) : null,
  ),
  'badge': (c, p, set) => GlassBadge.count(
    count: p.items.length * (p.v % 60),
    child: Icon(icon(p.v)),
  ),
  'progress': (c, p, set) => Column(
    children: [
      GlassProgressIndicator(value: p.on ? p.value : null),
      GlassProgressIndicator.circular(value: p.on ? null : p.value),
      GlassActivityIndicator(animating: p.enabled),
      GlassGauge(
        value: p.value,
        style: _pick(GlassGaugeStyle.values, p.v),
        label: const Text('Speed'),
        currentValueLabel: Text('${(p.value * 100).round()}'),
        minimumValueLabel: const Text('0'),
        maximumValueLabel: const Text('100'),
      ),
    ],
  ),
  'calendar': (c, p, set) => switch (p.v % 3) {
    0 => GlassCalendar(
      selected: p.date,
      onSelected: (d) => set(() => p.date = d),
      firstDate: first,
      lastDate: last,
      showWeekNumbers: p.v.isEven,
    ),
    1 => GlassCalendar.multiple(
      selectedDays: p.days,
      onDaysChanged: (d) => set(() => p.days = d),
      firstDate: first,
      lastDate: last,
      inline: p.v.isEven,
    ),
    _ => GlassMultiDatePicker(
      value: p.days,
      onChanged: p.enabled ? (d) => set(() => p.days = d) : null,
      firstDate: first,
      lastDate: last,
    ),
  },
  'datePicker': (c, p, set) => GlassDatePicker(
    value: p.date,
    onChanged: p.enabled ? (d) => set(() => p.date = d) : null,
    firstDate: first,
    lastDate: last,
    style: _pick(GlassDatePickerStyle.values, p.v),
    pickerMode: _pick(GlassDatePickerMode.values, p.v ~/ 3),
    use24HourFormat: p.v.isEven ? null : true,
  ),
  'dateWheel': (c, p, set) => GlassDateWheel(
    value: p.date,
    onChanged: p.enabled ? (d) => set(() => p.date = d) : null,
    firstDate: first,
    lastDate: last,
    pickerMode: _pick(GlassDatePickerMode.values, p.v),
  ),
  'disclosure': (c, p, set) => GlassDisclosureGroup(
    label: Text(label(p.v)),
    enabled: p.enabled,
    isExpanded: p.v.isEven ? p.on : null,
    onExpansionChanged: (v) => set(() => p.on = v),
    children: [
      for (final i in p.items)
        GlassListTile(key: ValueKey(i), title: Text(label(i))),
    ],
  ),
  'emptyState': (c, p, set) => SizedBox(
    height: 400,
    child: GlassEmptyState(
      icon: Icon(icon(p.v)),
      title: Text(label(p.v)),
      description: Text(label(p.v + 1)),
    ),
  ),
  'label': (c, p, set) => GlassLabel(
    title: Text(label(p.v)),
    icon: Icon(icon(p.v)),
    layout: _pick(GlassLabelLayout.values, p.v),
  ),
  'links': (c, p, set) => Wrap(
    children: [
      GlassLink(
        destination: Uri.parse('https://example.com'),
        label: label(p.v),
        onOpen: p.enabled ? (_) {} : null,
      ),
      GlassShareLink(onShare: p.enabled ? () {} : null),
      GlassPasteButton(
        onPaste: p.enabled ? (_) => set(() => p.on = !p.on) : null,
        systemControl: p.v.isEven,
        iconOnly: p.v % 3 == 0,
      ),
      GlassPhotosPicker(onPicked: p.enabled ? (_) {} : null),
    ],
  ),
  'glass': (c, p, set) => GlassGroup(
    spacing: 20,
    child: Wrap(
      spacing: 8,
      children: [
        for (final i in p.items)
          LiquidGlass(
            key: ValueKey(i),
            glassId: p.v.isEven ? 'g$i' : null,
            unionId: p.v % 3 == 0 ? 'u' : null,
            transition: _pick(GlassTransition.values, p.v),
            glass: _pick([
              Glass.regular,
              Glass.clear,
              Glass.regular.interactive(),
              Glass.tinted(Colors.pink),
              Glass.identity,
            ], p.v + i),
            shape: _pick(const [
              GlassShape.capsule(),
              GlassShape.circle(),
              GlassShape.rect(12),
              GlassShape.concentric(minimum: 4),
            ], p.v + i),
            onPressed: p.enabled && p.v % 3 != 1
                ? () => set(() => p.sel = i)
                : null,
            padding: const EdgeInsets.all(12),
            child: Text('${p.sel == i ? '*' : ''}$i'),
          ),
      ],
    ),
  ),
  'listSection': (c, p, set) => GlassListSection(
    header: p.v.isEven ? Text(label(p.v)) : null,
    footer: p.v % 3 == 0 ? Text(label(p.v + 1)) : null,
    children: [
      for (final i in p.items)
        GlassListTile(
          key: ValueKey(i),
          title: Text(label(p.v + i)),
          subtitle: i.isEven ? Text(label(i)) : null,
          leading: i.isOdd ? Icon(icon(i)) : null,
          value: i == 1 ? 'Value' : null,
          chevron: i == 0,
          enabled: p.enabled,
          onTap: () => set(() => p.sel = i),
        ),
      GlassToggleListTile(
        title: Text(label(p.v)),
        value: p.on,
        onChanged: p.enabled ? (v) => set(() => p.on = v) : null,
      ),
    ],
  ),
  'groupBox': (c, p, set) => GlassGroupBox(
    label: Text(label(p.v)),
    glass: p.v.isEven ? Glass.regular : null,
    child: Text(label(p.v + 1)),
  ),
  'menuButton': (c, p, set) => GlassMenuButton(
    items: menuItems(p, set),
    placement: _pick(GlassMenuPlacement.values, p.v),
    primaryAction: p.v % 3 == 0 ? () => set(() => p.on = !p.on) : null,
  ),
  'customMenu': (c, p, set) => GlassMenuButton.custom(
    items: menuItems(p, set),
    builder: (c, open) => GlassButton(
      onPressed: p.enabled ? open : null,
      child: Text(label(p.v)),
    ),
  ),
  'picker': (c, p, set) => GlassPicker<int>(
    items: [
      for (final i in p.items)
        GlassPickerItem(value: i, label: label(i), icon: icon(i)),
    ],
    selected: p.validSel,
    style: _pick(GlassPickerStyle.values, p.v),
    label: p.v.isEven ? Text(label(p.v)) : null,
    onChanged: p.enabled ? (v) => set(() => p.sel = v) : null,
  ),
  'wheel': (c, p, set) => GlassWheelPicker<int>(
    items: [
      for (final i in p.items) GlassPickerItem(value: i, label: label(i)),
    ],
    selected: p.validSel,
    onChanged: p.enabled ? (v) => set(() => p.sel = v) : null,
  ),
  'pageControl': (c, p, set) => GlassPageControl(
    count: p.items.length,
    currentPage: p.items.indexOf(p.validSel),
    onPageChanged: p.enabled ? (i) => set(() => p.sel = p.items[i]) : null,
  ),
  'pageView': (c, p, set) => SizedBox(
    height: 180,
    child: GlassPageView(
      indexDisplayMode: _pick(GlassPageIndexDisplayMode.values, p.v),
      children: [
        for (final i in p.items) Center(key: ValueKey(i), child: Text('$i')),
      ],
    ),
  ),
  'popover': (c, p, set) => GlassPopoverAnchor(
    popoverBuilder: (_) =>
        Padding(padding: const EdgeInsets.all(16), child: Text(label(p.v))),
    builder: (c, open) => GlassButton(
      onPressed: p.enabled ? open : null,
      child: const Text('Popover'),
    ),
  ),
  'searchField': (c, p, set) => GlassSearchField(
    placeholder: 'Search',
    onChanged: (_) => set(() => p.on = true),
  ),
  'textField': (c, p, set) => p.v % 3 == 0
      ? GlassTextField.password(
          enabled: p.enabled,
          errorText: p.on ? label(p.v) : null,
        )
      : GlassTextField(
          placeholder: label(p.v),
          enabled: p.enabled,
          clearButton: p.v.isEven,
          maxLines: p.v % 5 == 0 ? null : 1,
          prefix: p.v.isOdd ? Icon(icon(p.v)) : null,
          errorText: p.on ? label(p.v) : null,
          onSubmitted: (_) => set(() => p.on = !p.on),
        ),
  'textEditor': (c, p, set) =>
      GlassTextEditor(height: 120, enabled: p.enabled, placeholder: 'Notes'),
  'keyboardToolbar': (c, p, set) => GlassKeyboardToolbar(
    children: [
      GlassButton.icon(onPressed: () {}, icon: icon(0), semanticLabel: 'Up'),
      const GlassToolbarSpacer(),
      GlassButton(
        onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: const Text('Done'),
      ),
    ],
    child: const GlassTextField(placeholder: 'With toolbar'),
  ),
  'swipe': (c, p, set) => GlassSwipeActions(
    groupTag: p.v.isEven ? 'rows' : null,
    allowsFullSwipe: p.v % 3 != 0,
    leading: [
      GlassSwipeAction(
        icon: icon(0),
        label: 'Pin',
        onPressed: () => set(() => p.on = !p.on),
      ),
    ],
    trailing: [
      for (final i in p.items.take(3))
        GlassSwipeAction(
          icon: icon(i),
          label: label(i),
          destructive: i == 0,
          confirm: i == 0 && p.v % 4 == 0 ? () async => p.on : null,
          onPressed: () => set(() => p.sel = i),
        ),
    ],
    child: GlassListTile(title: Text(label(p.v)), onTap: () {}),
  ),
  'tip': (c, p, set) => GlassTipView(tip: _tip(p, set)),
  'popoverTip': (c, p, set) =>
      GlassPopoverTip(tip: _tip(p, set), child: Icon(icon(p.v))),
  'photoZoom': (c, p, set) => GlassZoomSource(
    id: 'zoom${p.id}',
    borderRadius: BorderRadius.circular(16),
    child: GestureDetector(
      onTap: () => unawaited(
        pushGlassZoom<void>(
          c,
          sourceId: 'zoom${p.id}',
          builder: (_) => const GlassScaffold(
            navigationBar: GlassNavigationBar(title: Text('Zoomed')),
            body: Center(child: Text('Zoomed page')),
          ),
        ),
      ),
      child: Container(width: 120, height: 80, color: Colors.purple),
    ),
  ),
  'fab': (c, p, set) => p.v.isEven
      ? GlassFloatingActionButton(
          heroTag: 'fab${p.id}',
          onPressed: p.enabled ? () {} : null,
          icon: icon(p.v),
          semanticLabel: 'Add',
          tooltip: p.v % 4 == 0 ? 'Add' : null,
        )
      : GlassFloatingActionButton.extended(
          heroTag: 'fab${p.id}',
          onPressed: p.enabled ? () {} : null,
          icon: icon(p.v),
          label: Text(label(p.v)),
        ),
  'toolbar': (c, p, set) => GlassToolbar(
    children: [
      for (final i in p.items.take(3))
        GlassButton.icon(
          key: ValueKey(i),
          onPressed: p.enabled ? () => set(() => p.sel = i) : null,
          icon: icon(i),
          semanticLabel: 't$i',
        ),
      const GlassToolbarSpacer(),
      GlassMenuButton(items: menuItems(p, set)),
    ],
  ),
  'selectable': (c, p, set) => SelectionArea(
    contextMenuBuilder: (_, state) =>
        GlassTextSelectionToolbar.selectableRegion(
          selectableRegionState: state,
        ),
    child: const Text('Selectable words to pick from'),
  ),
};

/// The page layouts around the parts.
const shellCount = 11;

/// A page: a shell holding [parts].
class StressPage extends StatefulWidget {
  /// Creates a page.
  const StressPage({
    super.key,
    required this.shell,
    required this.parts,
    required this.set,
    this.option = 0,
  });

  /// Which layout, below [shellCount].
  final int shell;

  /// Picks the shell's optional arguments.
  final int option;

  /// The components, in order.
  final List<Part> parts;

  /// Rebuilds the host.
  final SetPart set;

  @override
  State<StressPage> createState() => _StressPageState();
}

class _StressPageState extends State<StressPage> {
  int _tab = 0;
  bool _inspector = false;
  final _split = GlassSplitViewController();

  @override
  void dispose() {
    _split.dispose();
    super.dispose();
  }

  List<Widget> _rows(BuildContext context) => [
    for (final p in widget.parts)
      Padding(
        key: ValueKey(p.id),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: Builder(builder: (c) => partKinds[p.kind]!(c, p, widget.set)),
        ),
      ),
  ];

  GlassTabBar _tabBar() {
    final o = widget.option;
    final count = 2 + o % 4;
    return GlassTabBar(
      items: [
        for (var i = 0; i < count; i++)
          GlassTabBarItem(
            icon: icon(i),
            label: label(o + i),
            badge: i == 1 && o.isEven ? '3' : null,
          ),
      ],
      selectedIndex: _tab.clamp(0, count - 1),
      onSelected: (i) => setState(() => _tab = i),
      onSearch: o % 3 == 0 ? () {} : null,
      style: _pick(GlassTabBarStyle.values, o ~/ 2),
      materialStyle: _pick(GlassMaterialTabBarStyle.values, o),
      minimizeBehavior: _pick(GlassTabBarMinimizeBehavior.values, o),
    );
  }

  GlassNavigationBar _bar() => GlassNavigationBar(
    title: Text(label(widget.option)),
    subtitle: widget.option % 3 == 0 ? const Text('Subtitle') : null,
    scrollEdgeStyle: _pick(GlassScrollEdgeStyle.values, widget.option),
    actions: [
      GlassButton.icon(
        onPressed: () => setState(() => _inspector = !_inspector),
        icon: icon(1),
        semanticLabel: 'Inspector',
      ),
      if (widget.option.isEven)
        GlassMenuButton(
          items: [GlassMenuItem(label: 'A', onSelected: () {})],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final rows = _rows(context);
    final o = widget.option;
    return switch (widget.shell % shellCount) {
      0 => GlassScaffold(
        navigationBar: _bar(),
        tabBar: _tabBar(),
        bottomAccessory: o.isEven
            ? GlassBottomAccessory(
                onPressed: () {},
                child: const Text('Now playing'),
              )
            : null,
        floatingActionButton: GlassFloatingActionButton(
          heroTag: null,
          onPressed: () {},
          icon: icon(0),
          semanticLabel: 'New',
        ),
        body: ListView(children: rows),
      ),
      1 => Scaffold(
        extendBodyBehindAppBar: true,
        appBar: _bar(),
        body: ListView(children: rows),
        bottomNavigationBar: _tabBar(),
      ),
      2 => GlassScaffold(
        tabBar: o.isEven ? _tabBar() : null,
        body: GlassLargeTitleScrollView(
          navigationBar: SliverGlassNavigationBar(
            largeTitle: Text(label(o)),
            subtitle: o % 3 == 0 ? const Text('Subtitle') : null,
          ),
          body: ListView(children: rows),
        ),
      ),
      3 => GlassScaffold(
        navigationBar: _bar(),
        body: GlassSearchable(
          placement: _pick(GlassSearchablePlacement.values, o),
          scopes: o % 3 == 0 ? const ['All', 'Mine'] : null,
          suggestionsBuilder: o.isEven
              ? (_, search) => [
                  for (final s in ['Whales', 'Dolphins', search.text])
                    GlassSearchSuggestion(title: Text(s)),
                ]
              : null,
          child: ListView(children: rows),
        ),
      ),
      4 => GlassSplitView(
        controller: _split,
        sidebar: GlassScaffold(
          body: GlassSidebarList<int>(
            selection: _tab,
            onSelectionChanged: (i) {
              setState(() => _tab = i);
              _split.showColumn(GlassSplitViewColumn.detail);
            },
            sections: [
              GlassSidebarSection(
                header: const Text('Boxes'),
                items: [
                  for (var i = 0; i < 4; i++)
                    GlassSidebarItem(
                      value: i,
                      title: Text(label(i)),
                      icon: Icon(icon(i)),
                      badge: i == 2 ? '12' : null,
                      enabled: i != 3,
                    ),
                ],
              ),
            ],
          ),
        ),
        content: o % 3 == 0
            ? GlassScaffold(
                body: Center(
                  child: GlassButton(
                    onPressed: () =>
                        _split.showColumn(GlassSplitViewColumn.detail),
                    child: const Text('Content'),
                  ),
                ),
              )
            : null,
        detail: GlassScaffold(
          navigationBar: GlassNavigationBar(
            leading: GlassSplitViewSidebarButton(controller: _split),
            title: const Text('Detail'),
          ),
          body: ListView(children: rows),
        ),
      ),
      5 => GlassInspector(
        isPresented: _inspector,
        onPresentedChanged: (v) => setState(() => _inspector = v),
        detents: o.isEven
            ? const [GlassSheetDetent.medium, GlassSheetDetent.large]
            : const [GlassSheetDetent.large],
        inspector: (_) => ListView(
          children: [
            for (var i = 0; i < 6; i++) GlassListTile(title: Text(label(i))),
          ],
        ),
        child: GlassScaffold(
          navigationBar: _bar(),
          body: ListView(children: rows),
        ),
      ),
      6 => Scaffold(
        body: GlassBottomActionBar(
          actions: [
            GlassButton(onPressed: () {}, child: Text(label(o))),
            if (o.isEven)
              GlassButton(onPressed: () {}, child: const Text('Buy')),
          ],
          child: GlassSafeAreaBar(
            edge: _pick(GlassSafeAreaEdge.values, o),
            bar: GlassButton.icon(
              onPressed: () {},
              icon: icon(o),
              semanticLabel: 'Bar',
            ),
            child: ListView(children: rows),
          ),
        ),
      ),
      7 => GlassScaffold(
        navigationBar: _bar(),
        body: GlassRefresh(
          onRefresh: () async {},
          child: GlassScrollIndicators(
            visibility: _pick(GlassScrollIndicatorVisibility.values, o),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: rows,
            ),
          ),
        ),
      ),
      8 => GlassScaffold(
        navigationBar: _bar(),
        toolbar: GlassToolbar(
          children: [
            GlassButton.icon(
              onPressed: () {},
              icon: icon(o),
              semanticLabel: 'Tool',
            ),
            const GlassToolbarSpacer(),
            GlassButton.icon(
              onPressed: () {},
              icon: icon(o + 1),
              semanticLabel: 'Tool 2',
            ),
          ],
        ),
        body: o.isEven
            ? GlassForm(children: rows)
            : GlassPlainList(
                stickyHeaders: o % 3 != 0,
                sections: [
                  for (var i = 0; i < rows.length; i++)
                    GlassPlainListSection(
                      key: rows[i].key,
                      header: Text(label(i)),
                      children: [rows[i]],
                    ),
                ],
              ),
      ),
      9 => Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverGlassNavigationBar(largeTitle: Text(label(o))),
            SliverGlassRefresh(onRefresh: () async {}),
            SliverList.list(children: rows),
          ],
        ),
      ),
      _ => Scaffold(
        body: GlassBackdropSource(
          child: GlassLayerScope(
            child: GlassBatch(child: ListView(children: rows)),
          ),
        ),
      ),
    };
  }
}

/// A sheet's or cover's content: a few parts of its own.
class PartsColumn extends StatefulWidget {
  /// Creates parts from [seed].
  const PartsColumn({super.key, required this.seed, this.controller});

  /// Picks the parts.
  final int seed;

  /// The sheet's scroll controller.
  final ScrollController? controller;

  @override
  State<PartsColumn> createState() => _PartsColumnState();
}

class _PartsColumnState extends State<PartsColumn> {
  late final _parts = [
    for (var i = 0; i < 3; i++)
      Part(
        1000 + i,
        partKinds.keys.elementAt((widget.seed + i * 7) % partKinds.length),
        widget.seed + i,
      ),
  ];

  @override
  Widget build(BuildContext context) => ListView(
    controller: widget.controller,
    shrinkWrap: widget.controller == null,
    children: [
      for (final p in _parts)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            heightFactor: 1,
            child: Builder(
              builder: (c) => partKinds[p.kind]!(c, p, (f) {
                f();
                if (mounted) setState(() {});
              }),
            ),
          ),
        ),
    ],
  );
}

/// Presentations the `open` step shows, by name.
final Map<String, void Function(BuildContext, int)> presentations = {
  'alert': (c, r) => unawaited(
    showGlassAlert(
      context: c,
      title: label(r),
      message: r.isEven ? label(r + 1) : null,
      icon: r % 3 == 0 ? Icon(icon(r)) : null,
      content: r % 5 == 0 ? const GlassTextField(placeholder: 'In it') : null,
      actions: [
        for (var i = 0; i <= r % 4; i++) GlassDialogAction(label: label(r + i)),
      ],
    ),
  ),
  'confirm': (c, r) => unawaited(
    showGlassConfirmationDialog(
      context: c,
      title: r.isEven ? label(r) : null,
      actions: [
        for (var i = 0; i <= r % 4; i++) GlassDialogAction(label: label(r + i)),
      ],
    ),
  ),
  'actionSheet': (c, r) => unawaited(
    showGlassActionSheet(
      context: c,
      title: r.isEven ? label(r) : null,
      actions: [
        for (var i = 0; i <= r % 9; i++) GlassDialogAction(label: label(r + i)),
      ],
      cancel: r % 3 == 0 ? const GlassDialogAction(label: 'Cancel') : null,
    ),
  ),
  'textInput': (c, r) => unawaited(
    showGlassTextInputAlert(
      context: c,
      title: label(r),
      fields: [
        for (var i = 0; i <= r % 3; i++)
          GlassAlertTextField(placeholder: label(i), obscureText: i == 1),
      ],
      canConfirm: (v) => v.first.isNotEmpty,
    ),
  ),
  'sheet': (c, r) => unawaited(
    showGlassSheet<void>(
      context: c,
      detents: r.isEven
          ? const [GlassSheetDetent.medium, GlassSheetDetent.large]
          : r % 3 == 0
          ? const [GlassSheetDetent.fraction(.4)]
          : const [],
      builder: (_) => PartsColumn(seed: r),
    ),
  ),
  'scrollSheet': (c, r) => unawaited(
    showGlassScrollableSheet<void>(
      context: c,
      builder: (_, controller) => PartsColumn(seed: r, controller: controller),
    ),
  ),
  'popover': (c, r) => unawaited(
    showGlassPopover<void>(
      context: c,
      builder: (_) =>
          Padding(padding: const EdgeInsets.all(16), child: Text(label(r))),
    ),
  ),
  'date': (c, r) => unawaited(
    showGlassDatePicker(
      context: c,
      initialDate: DateTime(2026, 5, 14),
      firstDate: first,
      lastDate: last,
      style: r.isEven
          ? GlassDatePickerStyle.graphical
          : GlassDatePickerStyle.wheel,
    ),
  ),
  'dateRange': (c, r) => unawaited(
    showGlassDateRangePicker(context: c, firstDate: first, lastDate: last),
  ),
  'time': (c, r) => unawaited(
    showGlassTimePicker(
      context: c,
      initialTime: const GlassTimeOfDay(hour: 9, minute: 41),
    ),
  ),
  'toast': (c, r) => showGlassToast(
    c,
    message: label(r),
    icon: r.isEven ? icon(r) : null,
    action: r % 3 == 0
        ? GlassToastAction(label: 'Undo', onPressed: () {})
        : null,
    replace: r % 5 == 0,
  ),
  'cover': (c, r) => showGlassFullScreenCover<void>(
    context: c,
    dragToDismiss: r.isEven,
    showsCloseButton: r % 3 == 0,
    builder: (_) => Scaffold(body: PartsColumn(seed: r)),
  ),
};
