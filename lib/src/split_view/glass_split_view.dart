import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/effective_glass_mode.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../liquid_glass.dart';
import '../list/sidebar_column_scope.dart';
import '../tab_bar/tab_sidebar_metrics.dart';
import 'glass_split_view_column.dart';
import 'glass_split_view_controller.dart';

/// iOS's `NavigationSplitView`: a [sidebar], an optional [content] column
/// and a [detail] that sit side by side on a wide screen and collapse to
/// one pushed-over-the-other stack on a compact one.
///
/// ```dart
/// GlassSplitView(
///   sidebar: Builder(
///     builder: (context) => ListView(children: [
///       GlassListTile(
///         title: const Text('Inbox'),
///         onTap: () => GlassSplitView.of(context)
///             .showColumn(GlassSplitViewColumn.detail),
///       ),
///     ]),
///   ),
///   detail: const InboxDetail(),
/// )
/// ```
///
/// At [regularWidth] and wider the sidebar is a floating glass panel, as
/// in the sidebar of `GlassTabBarStyle.sidebarAdaptable`, with the page
/// beside it; narrower, only the column the controller's
/// [GlassSplitViewController.compactColumn] names shows, and changing it
/// slides the next column in as a push. On Android's back button a compact
/// view steps back a column before the route pops.
///
/// On the Material path the sidebar is a flat surface column with a
/// divider. Each column should bring its own bars (a `GlassScaffold`, say);
/// the view only lays them out. Column resizing and the `balanced` /
/// `prominentDetail` styles are not built.
class GlassSplitView extends StatefulWidget {
  /// Creates a two-column view, or three with a [content] column.
  const GlassSplitView({
    super.key,
    required this.sidebar,
    required this.detail,
    this.content,
    this.controller,
    this.sidebarWidth = _defaultSidebarWidth,
    this.contentWidth = 320,
    this.regularWidth = TabSidebarMetrics.regularWidth,
    this.mode,
  });

  /// The sidebar panel width measured in the iPad reference.
  static const double _defaultSidebarWidth = 320;

  /// The leading column, usually a list.
  final Widget sidebar;

  /// The middle column; null makes a two-column view.
  final Widget? content;

  /// The last column.
  final Widget detail;

  /// Drives and reports the shown columns; the view makes its own when null.
  final GlassSplitViewController? controller;

  /// The sidebar panel's width. Defaults to 320 pt as measured on iPad.
  final double sidebarWidth;

  /// The content column's width.
  final double contentWidth;

  /// The width from which the columns sit side by side.
  final double regularWidth;

  /// Rendering mode of the sidebar's glass; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// The controller of the nearest [GlassSplitView] above [context].
  static GlassSplitViewController of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<_SplitScope>()
        ?.notifier;
    assert(scope != null, 'No GlassSplitView above this context.');
    return scope!;
  }

  /// Like [of], or null outside a [GlassSplitView].
  static GlassSplitViewController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SplitScope>()?.notifier;

  @override
  State<GlassSplitView> createState() => _GlassSplitViewState();
}

class _SplitScope extends InheritedNotifier<GlassSplitViewController> {
  const _SplitScope({
    required GlassSplitViewController super.notifier,
    required super.child,
  });
}

const _curve = Curves.easeOutCubic;

class _GlassSplitViewState extends State<GlassSplitView> {
  /// The narrowest detail column: an iPhone's width.
  static const double _minDetailWidth = 320;

  GlassSplitViewController? _own;

  GlassSplitViewController get _controller =>
      widget.controller ?? (_own ??= GlassSplitViewController());

  /// Keep each column's state as the layout around it changes.
  final _keys = {for (final c in GlassSplitViewColumn.values) c: GlobalKey()};

  /// The columns kept mounted while a compact view shows another one: those
  /// behind it, and those a wide layout had shown.
  final _alive = <GlassSplitViewColumn>{};

  /// The compact view's column last built.
  int? _target;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  Widget _keyed(GlassSplitViewColumn c, Widget child) =>
      KeyedSubtree(key: _keys[c], child: child);

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  List<GlassSplitViewColumn> get _columns => [
    GlassSplitViewColumn.sidebar,
    if (widget.content != null) GlassSplitViewColumn.content,
    GlassSplitViewColumn.detail,
  ];

  Widget _column(GlassSplitViewColumn c) => switch (c) {
    GlassSplitViewColumn.sidebar => _sidebar(regular: false),
    GlassSplitViewColumn.content => _keyed(c, widget.content!),
    GlassSplitViewColumn.detail => _keyed(c, widget.detail),
  };

  /// The sidebar, telling a `GlassSidebarList` in it how it shows.
  Widget _sidebar({required bool regular}) => SidebarColumnScope(
    regular: regular,
    next: widget.content != null
        ? GlassSplitViewColumn.content
        : GlassSplitViewColumn.detail,
    child: _keyed(GlassSplitViewColumn.sidebar, widget.sidebar),
  );

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return _SplitScope(
      notifier: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => GlassModeBuilder(
          mode: widget.mode,
          builder: (context, effective) {
            final material = effective == EffectiveGlassMode.material;
            final view = LayoutBuilder(
              builder: (context, box) => box.maxWidth >= widget.regularWidth
                  ? _wide(context, controller, material, box.maxWidth)
                  : _compact(context, controller),
            );
            if (!material) return view;
            // A SnackBar shows in the outermost Scaffold: without this one,
            // in the Scaffold of every column.
            return Scaffold(
              primary: false,
              backgroundColor: Colors.transparent,
              resizeToAvoidBottomInset: false,
              body: view,
            );
          },
        ),
      ),
    );
  }

  // --- regular width ------------------------------------------------

  Widget _wide(
    BuildContext context,
    GlassSplitViewController controller,
    bool material,
    double width,
  ) {
    _alive.addAll(_columns);
    _target = null;
    final duration = _reduceMotion ? Duration.zero : TabSidebarMetrics.duration;
    final threeColumn = widget.content != null;
    final v = controller.visibility;
    final inset = material ? 0.0 : TabSidebarMetrics.sidebarInset;
    final sidebarSlot = widget.sidebarWidth + (material ? 0 : 2 * inset);
    final roomForAll =
        !threeColumn ||
        width - sidebarSlot - widget.contentWidth >= _minDetailWidth;
    if (controller.automaticShowsSidebar != roomForAll) {
      // The sidebar button follows; not during this layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.automaticShowsSidebar = roomForAll;
      });
    }
    final showSidebar = switch (v) {
      GlassSplitViewVisibility.automatic => roomForAll,
      GlassSplitViewVisibility.all => true,
      GlassSplitViewVisibility.doubleColumn => !threeColumn,
      GlassSplitViewVisibility.detailOnly => false,
    };
    final showContent = threeColumn && v != GlassSplitViewVisibility.detailOnly;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // A column takes a side safe area only on a screen edge it touches.
    Widget edges(Widget child, {bool leading = false, bool trailing = false}) =>
        MediaQuery.removePadding(
          context: context,
          removeLeft: !(rtl ? trailing : leading),
          removeRight: !(rtl ? leading : trailing),
          child: child,
        );
    if (!material && !threeColumn) {
      // iOS 26 floats the glass sidebar over the detail, which runs
      // full width under it with its safe area pushed past the panel.
      return _Overlaid(
        visible: showSidebar,
        width: sidebarSlot,
        duration: duration,
        sidebar: _sidebarPanel(context, material, inset),
        detail: _column(GlassSplitViewColumn.detail),
      );
    }
    return Row(
      children: [
        _Slot(
          visible: showSidebar,
          width: sidebarSlot,
          duration: duration,
          child: edges(
            Builder(
              builder: (context) => _sidebarPanel(context, material, inset),
            ),
            leading: true,
          ),
        ),
        if (threeColumn)
          _Slot(
            visible: showContent,
            width: widget.contentWidth,
            duration: duration,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: BorderDirectional(
                  end: BorderSide(
                    color: Theme.of(context).dividerColor
                        .withValues(alpha: 0.3),
                    width: 0.5,
                  ),
                ),
              ),
              child: edges(
                _column(GlassSplitViewColumn.content),
                leading: !showSidebar,
              ),
            ),
          ),
        Expanded(
          // With all three open in portrait, the detail moves aside, off
          // the trailing edge, rather than squeeze.
          child: LayoutBuilder(
            builder: (context, box) {
              final room = math.max(_minDetailWidth, box.maxWidth);
              return ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  minWidth: room,
                  maxWidth: room,
                  child: edges(
                    _column(GlassSplitViewColumn.detail),
                    leading: !showSidebar && !showContent,
                    trailing: true,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _sidebarPanel(BuildContext context, bool material, double inset) {
    if (material) {
      return Material(
        color: Theme.of(context).colorScheme.surfaceContainer,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: BorderDirectional(
              end: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: _sidebar(regular: true),
        ),
      );
    }
    final pad = MediaQuery.paddingOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // What of the leading safe area reaches into the floating panel.
    final side = math.max(0.0, (rtl ? pad.right : pad.left) - inset);
    final panel = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: pad.top + inset,
        // The panel runs down over the home indicator, as UIKit's does.
        bottom: inset,
        left: inset,
        right: inset,
      ),
      child: LayoutBuilder(
        builder: (context, box) => LiquidGlass(
          mode: widget.mode,
          shape: const GlassShape.rect(TabSidebarMetrics.sidebarRadius),
          child: SizedBox(
            width: box.maxWidth,
            height: box.maxHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                TabSidebarMetrics.sidebarRadius,
              ),
              child: MediaQuery(
                data: panel.copyWith(
                  padding: EdgeInsets.only(
                    left: rtl ? 0 : side,
                    right: rtl ? side : 0,
                  ),
                  viewPadding: EdgeInsets.only(
                    left: rtl ? 0 : side,
                    right: rtl ? side : 0,
                  ),
                ),
                child: _sidebar(regular: true),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- compact width ------------------------------------------------

  Widget _compact(BuildContext context, GlassSplitViewController controller) {
    final columns = _columns;
    final target = columns.contains(controller.compactColumn)
        ? columns.indexOf(controller.compactColumn)
        : columns.length - 1;
    // Popped columns go once they are out of view.
    if (_target case final last? when target < last) {
      _alive.removeAll(columns.skip(target + 1));
    }
    _target = target;
    return PopScope(
      canPop: target == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && target > 0) {
          controller.compactColumn = columns[target - 1];
        }
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: target.toDouble()),
        duration: _reduceMotion ? Duration.zero : TabSidebarMetrics.duration,
        curve: _curve,
        builder: (context, pos, _) => LayoutBuilder(
          builder: (context, box) {
            final sign = Directionality.of(context) == TextDirection.rtl
                ? -1
                : 1;
            return ClipRect(
              child: Stack(
                children: [
                  for (var i = 0; i < columns.length; i++)
                    if ((i - pos).abs() < 1 ||
                        i == target ||
                        _alive.contains(columns[i]))
                      Positioned.fill(
                        key: ValueKey(columns[i]),
                        left: _shift(i - pos, box.maxWidth) * sign,
                        right: -_shift(i - pos, box.maxWidth) * sign,
                        child: _compactPage(
                          columns[i],
                          i - pos,
                          shown: (i - pos).abs() < 1 || i == target,
                          keep: i <= target,
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // A pushed column slides over the one behind it, which drifts a third
  // of the way out, as UINavigationController does.
  double _shift(double d, double width) => d >= 0 ? d * width : d * width / 3;

  Widget _compactPage(
    GlassSplitViewColumn c,
    double d, {
    required bool shown,
    required bool keep,
  }) {
    if (shown && keep) _alive.add(c);
    final page = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        color: Colors.black.withValues(
          alpha: d < 0 ? 0.1 * math.min(1, -d) : 0,
        ),
      ),
      child: _column(c),
    );
    // A covered column keeps its state, but no focus, ticks, heroes or
    // paint.
    return Offstage(
      offstage: !shown,
      child: TickerMode(
        enabled: shown,
        child: HeroMode(
          enabled: shown,
          child: ExcludeFocus(excluding: !shown, child: page),
        ),
      ),
    );
  }
}

/// A column slot that animates its width to zero and keeps the column's
/// state while hidden.
class _Slot extends StatelessWidget {
  const _Slot({
    required this.visible,
    required this.width,
    required this.duration,
    required this.child,
  });

  final bool visible;
  final double width;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: visible ? 1 : 0),
    duration: duration,
    curve: _curve,
    builder: (context, t, child) => ClipRect(
      child: SizedBox(
        width: width * t,
        child: OverflowBox(
          alignment: AlignmentDirectional.centerEnd,
          minWidth: width,
          maxWidth: width,
          child: Offstage(offstage: t == 0, child: child),
        ),
      ),
    ),
    child: child,
  );
}

/// The two-column glass layout: [detail] fills the view and [sidebar]
/// slides in over its leading edge, with the detail's leading safe-area
/// inset reaching the sidebar's slot so its content clears the panel,
/// and its top inset by TabSidebarMetrics.splitDetailTopInset.
class _Overlaid extends StatelessWidget {
  const _Overlaid({
    required this.visible,
    required this.width,
    required this.duration,
    required this.sidebar,
    required this.detail,
  });

  final bool visible;
  final double width;
  final Duration duration;
  final Widget sidebar;
  final Widget detail;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(end: visible ? 1 : 0),
    duration: duration,
    curve: _curve,
    builder: (context, t, _) {
      final mq = MediaQuery.of(context);
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final extra = width * t;
      // The detail also drops below the top margin the floating panel
      // keeps, so its bar lines up with the sidebar's.
      // The panel covers the leading safe area, so the two do not add up.
      EdgeInsets grow(EdgeInsets e) =>
          (rtl
                  ? e.copyWith(right: math.max(e.right, extra))
                  : e.copyWith(left: math.max(e.left, extra)))
              .copyWith(top: e.top + TabSidebarMetrics.splitDetailTopInset);
      return Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              data: mq.copyWith(
                padding: grow(mq.padding),
                viewPadding: grow(mq.viewPadding),
              ),
              child: detail,
            ),
          ),
          PositionedDirectional(
            start: -width * (1 - t),
            top: 0,
            bottom: 0,
            width: width,
            child: Offstage(offstage: t == 0, child: sidebar),
          ),
        ],
      );
    },
  );
}
