import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../core/effective_glass_mode.dart';
import '../core/glass_environment.dart';
import '../core/glass_render_mode.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../foreground/glass_backdrop_source.dart';
import '../layer/glass_layer_scope.dart';
import '../native/glass_batch.dart';
import '../navigation/glass_navigation_bar.dart';
import '../navigation/nav_bar_metrics.dart';
import '../platform/glass_platform.dart';
import '../tab_bar/glass_tab_bar.dart';
import '../tab_bar/glass_tab_bar_minimize_behavior.dart';
import '../tab_bar/glass_tab_bar_style.dart';
import '../tab_bar/glass_tab_sidebar.dart';
import '../tab_bar/tab_bar_edge_to_edge.dart';
import '../tab_bar/tab_bar_fill_scope.dart';
import '../tab_bar/tab_bar_metrics.dart';
import '../tab_bar/tab_bar_minimize_controller.dart';
import '../tab_bar/tab_bar_minimize_scope.dart';
import '../tab_bar/tab_lens.dart';
import '../tab_bar/tab_sidebar_metrics.dart';
import '../toolbar/toolbar_metrics.dart';
import 'glass_page_color.dart';
import 'scaffold_metrics.dart';
import 'tab_bar_scroll_edge.dart';

/// An iOS 26 screen in one widget: content running under a
/// [navigationBar] at the top and a floating [tabBar] or [toolbar] (with an
/// optional [bottomAccessory]) at the bottom, and an optional
/// [floatingActionButton] above them.
///
/// ```dart
/// GlassScaffold(
///   navigationBar: const GlassNavigationBar(title: Text('Inbox')),
///   tabBar: GlassTabBar(
///     items: tabs,
///     selectedIndex: tab,
///     onSelected: (i) => setState(() => tab = i),
///   ),
///   body: ListView(children: rows),
/// )
/// ```
///
/// The body fills the screen, so the glass has content to refract, and its
/// [MediaQuery] padding grows by the bars, so scroll views and [SafeArea]s
/// in it keep their content clear of them, as iOS's safe area does. The
/// body is a [GlassBackdropSource] unless [sampleBackdrop] is false.
///
/// While the software keyboard is open the bottom bars and the
/// [floatingActionButton] step aside (see [hideBottomBarsWithKeyboard]).
///
/// On the Material path the same layout holds Material's bars.
/// Android shader glass shares a local layer, including during page transitions.
class GlassScaffold extends StatefulWidget {
  /// Creates a scaffold.
  const GlassScaffold({
    super.key,
    required this.body,
    this.navigationBar,
    this.tabBar,
    this.toolbar,
    this.bottomAccessory,
    this.floatingActionButton,
    this.backgroundColor,
    this.sampleBackdrop = true,
    this.hideBottomBarsWithKeyboard = true,
  }) : assert(
         tabBar == null || toolbar == null,
         'A screen has a tab bar or a toolbar at the bottom, not both.',
       );

  /// The screen's content, drawn behind the bars.
  final Widget body;

  /// The bar at the top, usually a `GlassNavigationBar`.
  final PreferredSizeWidget? navigationBar;

  /// The floating tab bar at the bottom.
  final GlassTabBar? tabBar;

  /// The floating bottom toolbar, usually a `GlassToolbar`, in place of a
  /// [tabBar].
  final PreferredSizeWidget? toolbar;

  /// A bar floating just above [tabBar], usually a [GlassBottomAccessory].
  final PreferredSizeWidget? bottomAccessory;

  /// A button floating at the end of the screen, just above the bottom
  /// bars (or the safe area without them), usually a
  /// `GlassFloatingActionButton`. It does not pad the body.
  final Widget? floatingActionButton;

  /// The page colour. Defaults to the theme's scaffold background.
  final Color? backgroundColor;

  /// Whether glass samples the body to pick readable label colours (see
  /// [GlassBackdropSource]); costs a small GPU readback every 250 ms.
  final bool sampleBackdrop;

  /// Whether the [tabBar], [toolbar], [bottomAccessory] and
  /// [floatingActionButton] hide while the software keyboard is open
  /// (`MediaQuery.viewInsetsOf(context).bottom > 0`).
  ///
  /// On by default: iOS leaves its tab bar behind the keyboard, covered,
  /// while Flutter's scaffold lifts its body above the keyboard, which
  /// would carry the floating bars up onto it. Hidden, the bars keep their
  /// state and the body is padded only by the safe area, so it scrolls a
  /// focused field into view right above the keyboard.
  ///
  /// The bars stay while focus is inside them, so a text field in the
  /// toolbar or accessory rides on the keyboard as an input bar would.
  /// Turn it off to keep the bars above the keyboard always.
  final bool hideBottomBarsWithKeyboard;

  /// The tab bar draws shader glass wherever shaders run (so its lens can
  /// refract it); native glass next to it leaves the shader a band it
  /// cannot sample. The accessory takes the same path, unless the app
  /// chose one for it.
  static Widget _sameGlassAsTabBar(
    BuildContext context,
    GlassTabBar tabBar,
    Widget accessory,
  ) {
    if (!GlassPlatform.instance.environment.value.shaderSupported) {
      return accessory;
    }
    final theme = LiquidGlassTheme.of(context);
    // UIKit draws the accessory in the tab bar's material, so the shader
    // draws it with the bar's glass too.
    return LiquidGlassTheme(
      data: theme.copyWith(defaultMode: tabBar.mode ?? GlassRenderMode.shader),
      child: Builder(builder: (context) => withTabBarGlass(context, accessory)),
    );
  }

  @override
  State<GlassScaffold> createState() => _GlassScaffoldState();
}

class _GlassScaffoldState extends State<GlassScaffold> {
  /// Holds no focus itself; tells whether focus is in the bottom bars.
  final _barsFocus = FocusNode(
    debugLabel: 'GlassScaffold bars',
    canRequestFocus: false,
    skipTraversal: true,
  );

  /// Shrinks the tab bar on scroll (GlassTabBar.minimizeBehavior).
  final _minimize = TabBarMinimizeController();

  /// Keep the body's and the tab bar's state when what wraps them changes
  /// (a tab bar hidden, an accessory shown, a resize).
  final _bodyKey = GlobalKey();
  final _tabBarKey = GlobalKey();

  @override
  void dispose() {
    _barsFocus.dispose();
    _minimize.dispose();
    super.dispose();
  }

  /// Whether the body scrolls (shows the tab bar's scroll edge).
  bool _scrolls = false;

  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.depth == 0 &&
        n.metrics.axis == Axis.vertical &&
        n.metrics.maxScrollExtent > n.metrics.minScrollExtent &&
        !_scrolls) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _scrolls = true);
      });
    }
    return false;
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 &&
        n.metrics.axis == Axis.vertical &&
        (n is ScrollUpdateNotification || n is ScrollEndNotification)) {
      _minimize.scrolled(
        n.metrics.pixels,
        n.metrics.minScrollExtent,
        n.context,
      );
    }
    return false;
  }

  // The accessory above the bar; when the bar minimizes it slides into the
  // bar's row beside the circle, as iOS 26.4 does.
  Widget _accessory(
    BuildContext context,
    PreferredSizeWidget accessory,
    GlassTabBar? tabBar,
    EdgeInsetsDirectional sides,
  ) {
    final h = accessory.preferredSize.height;
    final child = tabBar == null
        ? accessory
        : GlassScaffold._sameGlassAsTabBar(context, tabBar, accessory);
    if (tabBar?.minimizeBehavior != GlassTabBarMinimizeBehavior.onScrollDown) {
      return PositionedDirectional(
        top: 0,
        start: ScaffoldMetrics.accessoryInset + sides.start,
        end: ScaffoldMetrics.accessoryInset + sides.end,
        height: h,
        child: child,
      );
    }
    final rowTop =
        h +
        ScaffoldMetrics.accessoryGap +
        (tabBar!.height - TabBarMetrics.minimizedSize) / 2;
    return ListenableBuilder(
      listenable: _minimize,
      builder: (context, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: _minimize.minimized ? 1 : 0),
        duration: ScaffoldMetrics.accessoryMinimizeDuration,
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => PositionedDirectional(
          top: lerpDouble(0, rowTop, t),
          start:
              sides.start +
              lerpDouble(
                ScaffoldMetrics.accessoryInset,
                ScaffoldMetrics.accessoryMinimizedStart,
                t,
              )!,
          end:
              sides.end +
              lerpDouble(
                ScaffoldMetrics.accessoryInset,
                ScaffoldMetrics.accessoryMinimizedEnd,
                t,
              )!,
          height: lerpDouble(h, TabBarMetrics.minimizedSize, t),
          child: child!,
        ),
        child: child,
      ),
    );
  }

  /// The navigation bar, sized by the app's `AppBarTheme` when it is
  /// Material here (its own [GlassNavigationBar.preferredSize] cannot read
  /// the theme's default mode).
  PreferredSizeWidget? _appBar(BuildContext context) {
    final bar = widget.navigationBar;
    if (bar is! GlassNavigationBar) return bar;
    final material =
        resolveGlassMode(
          requested: bar.mode ?? LiquidGlassTheme.of(context).defaultMode,
          environment: GlassPlatform.instance.environment.value,
          highContrast: MediaQuery.highContrastOf(context),
          supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
              .supportLiquidGlassOnAndroid,
        ) ==
        EffectiveGlassMode.material;
    // Wrapped on both paths, so a switch between them keeps the bar's state.
    return PreferredSize(
      preferredSize: Size.fromHeight(
        material
            ? AppBar.preferredHeightFor(context, bar.materialPreferredSize)
            : NavBarMetrics.barHeight,
      ),
      child: bar,
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<GlassEnvironment>(
        valueListenable: GlassPlatform.instance.environment,
        builder: (context, _, _) => GlassLayerScope(
          child: GlassPageColorHost(child: Builder(builder: _build)),
        ),
      );

  Widget _build(BuildContext context) {
    final widget = this.widget;
    final media = MediaQuery.of(context);
    final safeBottom = media.padding.bottom;
    // The side safe areas (a landscape notch), by reading direction.
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sides = EdgeInsetsDirectional.only(
      start: rtl ? media.padding.right : media.padding.left,
      end: rtl ? media.padding.left : media.padding.right,
    );
    final barPadding = const EdgeInsetsDirectional.symmetric(
      horizontal: ScaffoldMetrics.accessoryInset,
    ).add(sides);
    // What an enclosing scaffold's bars (its tab bar, say) take of the
    // bottom padding; this one's sit above them.
    final outer =
        context.dependOnInheritedWidgetOfExactType<_OuterBars>()?.inset ?? 0;
    // The bars step aside for the keyboard, unless it is typing into them.
    final hidden =
        widget.hideBottomBarsWithKeyboard &&
        media.viewInsets.bottom > 0 &&
        !_barsFocus.hasFocus;
    // `.sidebarAdaptable` on a regular width: the bar sits at the top.
    final sidebarBar =
        widget.tabBar?.style == GlassTabBarStyle.sidebarAdaptable &&
            media.size.width >= TabSidebarMetrics.regularWidth
        ? widget.tabBar
        : null;
    final tabBar = sidebarBar == null ? widget.tabBar : null;
    final toolbar = widget.toolbar;
    final accessory = widget.bottomAccessory;
    // Material's full-width bar sits on the bottom edge, safe area inside.
    final edgeToEdge = tabBar != null && tabBarEdgeToEdge(context, tabBar);
    final gap = edgeToEdge
        ? 0.0
        : outer > 0 && safeBottom >= outer
        ? safeBottom + ScaffoldMetrics.accessoryGap
        : safeBottom <= 0
        ? ScaffoldMetrics.tabBarBottomFlat
        : toolbar != null
        ? ToolbarMetrics.bottom
        : ScaffoldMetrics.tabBarBottom;
    var bars = 0.0;
    final bottomBar = tabBar != null || toolbar != null;
    if (tabBar != null) bars += tabBar.height;
    if (edgeToEdge) bars += safeBottom;
    if (toolbar != null) bars += toolbar.preferredSize.height;
    if (accessory != null) {
      bars += accessory.preferredSize.height;
      if (bottomBar) bars += ScaffoldMetrics.accessoryGap;
    }
    final bottomInset = bars > 0 && !hidden ? gap + bars : safeBottom;
    final fab = widget.floatingActionButton;
    Widget content = KeyedSubtree(key: _bodyKey, child: widget.body);
    final keyedTabBar = tabBar == null
        ? null
        : KeyedSubtree(key: _tabBarKey, child: tabBar);
    if (LiquidGlassTheme.of(context).batchImplicitGroups) {
      // Ungrouped glass in the body shares one native view (iOS 26+).
      content = GlassBatch(child: content);
    }
    if (tabBar?.minimizeBehavior == GlassTabBarMinimizeBehavior.onScrollDown) {
      content = NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: content,
      );
    }
    if (tabBar != null && !edgeToEdge) {
      content = NotificationListener<ScrollMetricsNotification>(
        onNotification: _onMetrics,
        child: content,
      );
    }
    if (sidebarBar != null) {
      content = GlassTabSidebar(tabBar: sidebarBar, child: content);
    }
    if (widget.sampleBackdrop) {
      // The page colour is part of what glass floats over: without it the
      // sampler reads a transparent body as dark, and labels on glass over
      // a light page turn white.
      content = GlassBackdropSource(
        // A Material, so that the ripples of the rows on it stay visible.
        child: Material(
          color:
              widget.backgroundColor ??
              Theme.of(context).scaffoldBackgroundColor,
          child: content,
        ),
      );
    }
    return Scaffold(
      backgroundColor: widget.backgroundColor,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: _appBar(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Builder(
            // Below the Scaffold, so the navigation bar's height is in the
            // top padding already.
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: MediaQuery.paddingOf(context)
                    .copyWith(bottom: bottomInset),
              ),
              child: _OuterBars(
                inset: bars > 0 && !hidden ? bottomInset : outer,
                child: content,
              ),
            ),
          ),
          if (_scrolls && tabBar != null && !edgeToEdge && !hidden)
            Positioned(
              key: const ValueKey('GlassScaffold.edge'),
              left: 0,
              right: 0,
              bottom: 0,
              child: TabBarScrollEdge(
                color:
                    GlassPageColor.maybeOf(context) ??
                    widget.backgroundColor ??
                    Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          if (bars > 0)
            PositionedDirectional(
              key: const ValueKey('GlassScaffold.bars'),
              start: 0,
              end: 0,
              bottom: gap,
              // Hidden, the bars stay mounted (keeping their state) but
              // neither paint, hit test nor tick.
              child: Visibility(
                visible: !hidden,
                maintainState: true,
                child: Focus(
                  focusNode: _barsFocus,
                  onFocusChange: (_) => setState(() {}),
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    // The accessory paints after the bars, so the tab lens's
                    // backdrop (what was painted before it) holds the page but
                    // not the accessory: iOS's lens never bends the accessory's
                    // content into its rim.
                    child: TabBarMinimizeScope(
                      controller: _minimize,
                      child: Stack(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (accessory != null)
                                SizedBox(
                                  height: accessory.preferredSize.height,
                                ),
                              if (accessory != null && bottomBar)
                                const SizedBox(
                                  height: ScaffoldMetrics.accessoryGap,
                                ),
                              if (tabBar != null)
                                edgeToEdge
                                    ? MediaQuery(
                                        data: media.removePadding(
                                          removeTop: true,
                                        ),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: keyedTabBar,
                                        ),
                                      )
                                    : accessory == null &&
                                          tabBar.onSearch == null
                                    ? Center(child: keyedTabBar)
                                    : tabBar.onSearch != null
                                    // The search tab spreads the bar across.
                                    ? Padding(
                                        padding: barPadding,
                                        child: keyedTabBar,
                                      )
                                    // As iOS 26: with an accessory the tab bar
                                    // widens to the accessory's width.
                                    : Padding(
                                        padding: barPadding,
                                        child: TabBarFillScope(
                                          child: keyedTabBar!,
                                        ),
                                      ),
                              ?toolbar,
                            ],
                          ),
                          if (accessory != null)
                            _accessory(context, accessory, tabBar, sides),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (fab != null)
            PositionedDirectional(
              key: const ValueKey('GlassScaffold.fab'),
              end: ScaffoldMetrics.floatingActionButtonMargin + sides.end,
              bottom: bottomInset + ScaffoldMetrics.floatingActionButtonMargin,
              child: Visibility(
                visible: !hidden,
                maintainState: true,
                child: fab,
              ),
            ),
        ],
      ),
    );
  }
}

/// How much of the bottom padding a scaffold's bars take, for a scaffold
/// inside its body to stack its own bars above them.
class _OuterBars extends InheritedWidget {
  const _OuterBars({required this.inset, required super.child});

  final double inset;

  @override
  bool updateShouldNotify(_OuterBars old) => old.inset != inset;
}
