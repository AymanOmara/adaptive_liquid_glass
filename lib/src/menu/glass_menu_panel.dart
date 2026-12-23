import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show RenderShiftedBox, BoxParentData;

import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../core/ios_text.dart';
import '../group/glass_group.dart';
import '../liquid_glass.dart';
import '../picker/picker_metrics.dart';
import 'glass_menu_item.dart';
import 'glass_menu_row.dart';
import 'menu_fit.dart';
import 'menu_metrics.dart';
import 'menu_sections.dart';

/// The glass panel of a menu: its rows on a [MenuMetrics.width] card, in
/// sections with dividers between them, and an open submenu's card over
/// the receded menu. Rows that don't fit the height it is given scroll.
class GlassMenuPanel extends StatefulWidget {
  /// Creates the panel; [onChoose] runs when an action row is tapped.
  const GlassMenuPanel({
    super.key,
    required this.items,
    required this.onChoose,
    this.mode,
    this.highlighted,
    this.width = MenuMetrics.width,
  });

  /// The items, top to bottom.
  final List<GlassMenuItem> items;

  /// Called with the tapped action.
  final ValueChanged<GlassMenuItem> onChoose;

  /// The rendering path.
  final GlassRenderMode? mode;

  /// The row a glide highlights, an index into the rows that show (see
  /// [GlassMenuPanelState.rowAt]), if any; see [GlassMenuController].
  final ValueListenable<int?>? highlighted;

  /// The panel's width: [MenuMetrics.width] for a menu's, narrower for a
  /// context menu's (`ContextMenuMetrics.menuWidth`); the rows' columns
  /// keep their distance from its centre.
  final double width;

  @override
  State<GlassMenuPanel> createState() => GlassMenuPanelState();
}

/// The panel's state: the open submenu and the rows a finger can glide
/// over.
class GlassMenuPanelState extends State<GlassMenuPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _recede = AnimationController(
    vsync: this,
    duration: MenuMetrics.submenu,
  );

  /// The open submenu; kept while it closes.
  GlassMenuItem? _submenu;

  /// The submenu card's top in the panel, where it fits.
  double _submenuTop = 0;

  /// How far down the panel the card may reach before it moves up instead.
  double _submenuBottom = double.infinity;

  /// Keeps the menu's rows, and how far they are scrolled, as a submenu
  /// opens over them.
  final GlobalKey _scroll = GlobalKey(debugLabel: 'GlassMenuPanel rows');

  /// The rows that respond to a finger, in order: the menu's, or the open
  /// submenu's (its own row first). Rebuilt with every build.
  final List<GlassMenuItem> _rows = [];
  final List<GlobalKey> _keys = [];

  /// Whether a submenu is open (or opening).
  bool get submenuOpen =>
      _submenu != null && _recede.status.isForwardOrCompleted;

  @override
  void didUpdateWidget(covariant GlassMenuPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_submenu case final open?) {
      // A parent that rebuilds hands over new item objects: stay on the
      // submenu with the same label, showing its new rows.
      _submenu =
          _find(widget.items, (i) => identical(i, open)) ??
          _find(widget.items, (i) => i.isSubmenu && i.label == open.label);
      if (_submenu == null) _recede.value = 0;
    }
  }

  static GlassMenuItem? _find(
    List<GlassMenuItem> items,
    bool Function(GlassMenuItem) test,
  ) {
    for (final item in items) {
      if (test(item)) return item;
      final inside = item.isSection ? _find(item.children, test) : null;
      if (inside != null) return inside;
    }
    return null;
  }

  @override
  void dispose() {
    _recede.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// The row under [globalPosition] that a finger can choose, as an index
  /// for [GlassMenuPanel.highlighted]; null over padding, a title, a
  /// divider or a disabled row.
  int? rowAt(Offset globalPosition) {
    for (var i = 0; i < _keys.length; i++) {
      final box = _keys[i].currentContext?.findRenderObject();
      if (box is! RenderBox || !box.hasSize) continue;
      final local = box.globalToLocal(globalPosition);
      if ((Offset.zero & box.size).contains(local)) {
        return _rows[i].enabled ? i : null;
      }
    }
    return null;
  }

  /// Activates row [index] as a tap on it does.
  void activateRow(int index) {
    if (index < 0 || index >= _rows.length) return;
    _tap(_rows[index], _keys[index]);
  }

  void _tap(GlassMenuItem item, GlobalKey key) {
    if (identical(item, _submenu)) return closeSubmenu();
    if (item.isSubmenu) return _openSubmenu(item, key);
    widget.onChoose(item);
  }

  void _openSubmenu(GlassMenuItem item, GlobalKey key) {
    final row = key.currentContext?.findRenderObject();
    final panel = context.findRenderObject();
    if (row is! RenderBox || panel is! RenderBox) return;
    // The menu recedes from its top: the submenu's own row lands on the
    // receded row.
    final y = row.localToGlobal(Offset.zero, ancestor: panel).dy;
    final top = panel.localToGlobal(Offset.zero).dy;
    setState(() {
      _submenu = item;
      _submenuBottom = math.max(
        panel.size.height,
        menuSpan(context, overlayRect(context)).bottom - top,
      );
      _submenuTop = y * MenuMetrics.recededScale - MenuMetrics.verticalPadding;
    });
    if (_reduceMotion) {
      _recede.value = 1;
    } else {
      _recede.forward();
    }
  }

  /// Closes the open submenu, back to the menu.
  void closeSubmenu() {
    if (_submenu == null) return;
    void done() {
      if (mounted) setState(() => _submenu = null);
    }

    if (_reduceMotion) {
      _recede.value = 0;
      done();
    } else {
      _recede.reverse().then((_) {
        if (_recede.value == 0) done();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final submenu = _submenu;
    final menu = GlassGroup(
      mode: widget.mode,
      child: LiquidGlass(
        mode: widget.mode,
        shape: const GlassShape.rect(MenuMetrics.cornerRadius),
        child: _scrolling(
          key: _scroll,
          child: _highlightable(
            (h) => _sections(
              widget.items,
              interactive: submenu == null,
              highlight: h,
            ),
            enabled: submenu == null,
          ),
        ),
      ),
    );
    return SizedBox(
      width: widget.width,
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        // Its own group: an overlay inherits its opener's scopes, and in a
        // bar's group the menu would merge with the buttons' capsule.
        child: submenu == null
            ? menu
            : Stack(
                children: [
                  AnimatedBuilder(
                    animation: _recede,
                    builder: (context, child) {
                      final t = Curves.easeOut.transform(_recede.value);
                      return Transform.scale(
                        scale: 1 - (1 - MenuMetrics.recededScale) * t,
                        alignment: AlignmentDirectional.topEnd.resolve(
                          Directionality.of(context),
                        ),
                        child: Opacity(
                          opacity: 1 - (1 - MenuMetrics.recededOpacity) * t,
                          child: child,
                        ),
                      );
                    },
                    child: ExcludeSemantics(child: IgnorePointer(child: menu)),
                  ),
                  // A tap on the receded menu goes back to it.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: closeSubmenu,
                    ),
                  ),
                  _SubmenuSlot(
                    top: _submenuTop,
                    bottom: _submenuBottom,
                    child: _card(submenu),
                  ),
                ],
              ),
      ),
    );
  }

  /// Rows that scroll once they are taller than the panel may be, cut by
  /// the card's corners.
  Widget _scrolling({Key? key, required Widget child}) => ClipRRect(
    borderRadius: BorderRadius.circular(MenuMetrics.cornerRadius),
    child: SingleChildScrollView(
      key: key,
      primary: false,
      padding: const EdgeInsets.symmetric(
        vertical: MenuMetrics.verticalPadding,
      ),
      child: child,
    ),
  );

  Widget _highlightable(
    Widget Function(int? highlight) build, {
    required bool enabled,
  }) {
    if (!enabled) return build(null);
    // The rows that show are indexed afresh with each build of them.
    Widget indexed(int? value) {
      _rows.clear();
      return build(value);
    }

    final listenable = widget.highlighted;
    if (listenable == null) return indexed(null);
    return ValueListenableBuilder<int?>(
      valueListenable: listenable,
      builder: (context, value, _) => indexed(value),
    );
  }

  Widget _card(GlassMenuItem submenu) => AnimatedBuilder(
    animation: _recede,
    builder: (context, child) {
      final t = Curves.easeOut.transform(_recede.value);
      return Opacity(
        opacity: t,
        child: Transform.scale(
          scale: 0.9 + 0.1 * t,
          alignment: Alignment.topCenter,
          child: child,
        ),
      );
    },
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          GlassColors.menuSubmenuCard,
          context,
        ),
        borderRadius: BorderRadius.circular(MenuMetrics.cornerRadius),
        boxShadow: const [
          BoxShadow(
            color: GlassColors.menuSubmenuShadow,
            blurRadius: 30,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: _scrolling(
        child: _highlightable(
          (h) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _row(
                submenu,
                icons: submenu.icon != null,
                highlight: h,
                trailing: CupertinoIcons.chevron_down,
                weight: FontWeight.w600,
              ),
              _divider(context),
              _sections(submenu.children, interactive: true, highlight: h),
            ],
          ),
          enabled: true,
        ),
      ),
    ),
  );

  Widget _sections(
    List<GlassMenuItem> items, {
    required bool interactive,
    int? highlight,
  }) {
    final choices = items.any(
      (i) =>
          i.checked != null ||
          (i.isSection && i.children.any((c) => c.checked != null)),
    );
    final sections = menuSections(items);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var s = 0; s < sections.length; s++) ...[
          // SwiftUI draws no separator line under a palette's swatch row;
          // the gap stays.
          if (s > 0)
            sections[s - 1].rows.any((r) => r.isPalette)
                ? const SizedBox(
                    height:
                        MenuMetrics.verticalPadding * 2 +
                        MenuMetrics.dividerThickness,
                  )
                : _divider(context),
          if (sections[s].title case final title?) _header(context, title),
          for (final item in sections[s].rows)
            if (item.isPalette)
              _palette(
                item,
                highlight: interactive ? highlight : null,
                interactive: interactive,
              )
            else
              _row(
                item,
                choices: choices,
                icons: sections[s].rows.any((r) => r.icon != null),
                highlight: interactive ? highlight : null,
                interactive: interactive,
                trailing: item.isSubmenu
                    ? CupertinoIcons.chevron_forward
                    : null,
              ),
        ],
      ],
    );
  }

  /// A palette picker's swatches side by side in equal cells, centred,
  /// each a row a finger can glide over.
  Widget _palette(
    GlassMenuItem palette, {
    int? highlight,
    required bool interactive,
  }) {
    final swatches = [
      for (final item in palette.children)
        if (!interactive)
          _PaletteSwatch(item: item, highlighted: false, onTap: null)
        else
          () {
            final index = _rows.length;
            _rows.add(item);
            if (_keys.length <= index) _keys.add(GlobalKey());
            final key = _keys[index];
            return _PaletteSwatch(
              key: key,
              item: item,
              highlighted: highlight == index,
              onTap: item.enabled ? () => _tap(item, key) : null,
            );
          }(),
    ];
    return SizedBox(
      height: PickerMetrics.paletteRowHeight,
      child: Semantics(
        container: true,
        label: palette.semanticLabel ?? palette.label,
        child: Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(mainAxisSize: MainAxisSize.min, children: swatches),
          ),
        ),
      ),
    );
  }

  Widget _row(
    GlassMenuItem item, {
    bool choices = false,
    required bool icons,
    int? highlight,
    bool interactive = true,
    IconData? trailing,
    FontWeight weight = FontWeight.w400,
  }) {
    if (!interactive) {
      return GlassMenuRow(
        item: item,
        onTap: null,
        choices: choices,
        icons: icons,
        trailing: trailing,
        weight: weight,
        inset: _inset,
      );
    }
    final index = _rows.length;
    _rows.add(item);
    if (_keys.length <= index) _keys.add(GlobalKey());
    final key = _keys[index];
    return GlassMenuRow(
      key: key,
      item: item,
      choices: choices,
      icons: icons,
      highlighted: highlight == index,
      trailing: trailing,
      weight: weight,
      inset: _inset,
      onTap: item.enabled ? () => _tap(item, key) : null,
    );
  }

  double get _inset => (widget.width - MenuMetrics.width) / 2;
}

/// Hangs an open submenu's card [top] from the panel's top, higher where it
/// would pass [bottom], and as tall as the panel may be at most.
class _SubmenuSlot extends SingleChildRenderObjectWidget {
  const _SubmenuSlot({
    required this.top,
    required this.bottom,
    required Widget super.child,
  });

  final double top;
  final double bottom;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSubmenuSlot(top, bottom);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSubmenuSlot).update(top, bottom);
}

class _RenderSubmenuSlot extends RenderShiftedBox {
  _RenderSubmenuSlot(this._top, this._bottom) : super(null);

  double _top, _bottom;

  void update(double top, double bottom) {
    if ((top, bottom) == (_top, _bottom)) return;
    _top = top;
    _bottom = bottom;
    markNeedsLayout();
  }

  double _topFor(double height, BoxConstraints c) =>
      math.max(0, math.min(_top, math.min(_bottom, c.maxHeight) - height));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final s = child!.getDryLayout(constraints.loosenHeight);
    return constraints.constrain(
      Size(s.width, _topFor(s.height, constraints) + s.height),
    );
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosenHeight, parentUsesSize: true);
    final top = _topFor(child.size.height, constraints);
    (child.parentData! as BoxParentData).offset = Offset(0, top);
    size = constraints.constrain(
      Size(child.size.width, top + child.size.height),
    );
  }
}

extension on BoxConstraints {
  BoxConstraints get loosenHeight => copyWith(minHeight: 0);
}

Widget _divider(BuildContext context) => Padding(
  padding: const EdgeInsetsDirectional.only(
    start: MenuMetrics.dividerStart,
    end: MenuMetrics.dividerEnd,
    top: MenuMetrics.verticalPadding,
    bottom: MenuMetrics.verticalPadding,
  ),
  child: SizedBox(
    height: MenuMetrics.dividerThickness,
    child: ColoredBox(
      color: CupertinoDynamicColor.resolve(GlassColors.menuSeparator, context),
    ),
  ),
);

Widget _header(BuildContext context, String title) {
  final scale =
      MediaQuery.textScalerOf(context).scale(MenuMetrics.headerFontSize) /
      MenuMetrics.headerFontSize;
  return ConstrainedBox(
    constraints: BoxConstraints(minHeight: MenuMetrics.headerHeight * scale),
    child: Padding(
      padding: const EdgeInsetsDirectional.only(
        start: MenuMetrics.headerStart,
        end: MenuMetrics.trailingPadding,
      ),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Baseline(
          baseline: MenuMetrics.headerBaseline * scale,
          baselineType: TextBaseline.alphabetic,
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: IOSText.style(
                MenuMetrics.headerFontSize,
                color: CupertinoDynamicColor.resolve(
                  GlassColors.secondaryLabel,
                  context,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// One swatch of a menu palette: the choice's icon tinted with its colour,
/// or a filled circle of its colour; the chosen one on a rounded square.
class _PaletteSwatch extends StatelessWidget {
  const _PaletteSwatch({
    super.key,
    required this.item,
    required this.highlighted,
    required this.onTap,
  });

  final GlassMenuItem item;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = CupertinoDynamicColor.resolve(
      item.color ?? GlassColors.label,
      context,
    );
    final glyph = item.icon == null
        ? Container(
            width: PickerMetrics.paletteSwatchSize,
            height: PickerMetrics.paletteSwatchSize,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          )
        : Icon(item.icon, size: PickerMetrics.paletteSwatchSize, color: color);
    final chosen = item.checked ?? false;
    final square = CupertinoDynamicColor.resolve(
      highlighted
          ? GlassColors.menuHighlight
          : GlassColors.menuPaletteSelection,
      context,
    );
    return Semantics(
      button: true,
      selected: chosen,
      enabled: onTap != null,
      label: item.semanticLabel ?? item.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: PickerMetrics.paletteSwatchPitch,
          height: PickerMetrics.paletteRowHeight,
          child: OverflowBox(
            maxHeight: PickerMetrics.paletteSelectionSize,
            child: Container(
              width: PickerMetrics.paletteSelectionSize,
              height: PickerMetrics.paletteSelectionSize,
              alignment: Alignment.center,
              decoration: chosen || highlighted
                  ? BoxDecoration(
                      color: square,
                      borderRadius: BorderRadius.circular(
                        PickerMetrics.paletteSelectionRadius,
                      ),
                    )
                  : null,
              child: Opacity(opacity: onTap == null ? 0.35 : 1, child: glyph),
            ),
          ),
        ),
      ),
    );
  }
}
