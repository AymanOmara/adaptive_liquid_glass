import 'package:material_ui/material_ui.dart';

import '../core/effective_glass_mode.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/render_mode_resolver.dart';
import '../platform/glass_platform.dart';
import 'glass_scroll_edge.dart';
import 'glass_scroll_edge_style.dart';
import 'nav_bar_content.dart';
import 'nav_bar_material_title.dart';
import 'nav_bar_metrics.dart';
import 'nav_bar_status_style.dart';

/// iOS 26's navigation bar with an inline title: no bar background, a glass
/// back button when the route can pop, a centred title and the actions
/// merged into one glass capsule. Use it as `Scaffold.appBar` with
/// `extendBodyBehindAppBar: true`. An [AppBar] on the Material path, styled
/// by the app's `AppBarTheme`; [materialBuilder] replaces it.
///
/// ```dart
/// Scaffold(
///   extendBodyBehindAppBar: true,
///   appBar: GlassNavigationBar(
///     title: const Text('Detail'),
///     actions: [
///       GlassButton.icon(
///         onPressed: share,
///         icon: CupertinoIcons.share,
///         semanticLabel: 'Share',
///       ),
///     ],
///   ),
///   body: content,
/// )
/// ```
class GlassNavigationBar extends StatefulWidget implements PreferredSizeWidget {
  /// Creates a navigation bar.
  const GlassNavigationBar({
    super.key,
    this.title,
    this.subtitle,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.actions = const [],
    this.mode,
    this.scrollEdgeStyle = GlassScrollEdgeStyle.uniform,
    this.materialBuilder,
  });

  /// The centred title.
  final Widget? title;

  /// A line under the title, as SwiftUI's `navigationSubtitle`. On the
  /// Material path it sits under the title in the [AppBar]'s title.
  final Widget? subtitle;

  /// Defaults to a `GlassBackButton` when the route can pop. An icon-only
  /// `GlassButton` here is a 44-pt circle, as SwiftUI's lone bar button.
  final Widget? leading;

  /// Whether to add the default back button.
  final bool automaticallyImplyLeading;

  /// Trailing items, usually `GlassButton.icon`s; merged into one capsule.
  final List<Widget> actions;

  /// Rendering mode; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// How content scrolled under the bar is blurred; see
  /// [GlassScrollEdgeStyle].
  final GlassScrollEdgeStyle scrollEdgeStyle;

  /// Returns the bar shown on the Material path in place of the default
  /// [AppBar], which it receives (title, leading and actions set, styling
  /// left to `AppBarTheme`). Its `preferredSize` sizes the Scaffold slot.
  ///
  /// ```dart
  /// materialBuilder: (bar) => AppBar(
  ///   title: bar.title,
  ///   leading: bar.leading,
  ///   actions: bar.actions,
  ///   backgroundColor: Colors.transparent,
  /// ),
  /// ```
  final PreferredSizeWidget Function(AppBar bar)? materialBuilder;

  /// The glass bar's height, or on the Material path the [materialBuilder]
  /// bar's or an [AppBar]'s, which a Scaffold reads from the app's
  /// `AppBarTheme.toolbarHeight`. Without a context the theme's default
  /// mode is not known: [mode], or auto.
  @override
  Size get preferredSize =>
      resolveGlassMode(
            requested: mode ?? GlassRenderMode.auto,
            environment: GlassPlatform.instance.environment.value,
            highContrast: false,
          ) ==
          EffectiveGlassMode.material
      ? materialPreferredSize
      : const Size.fromHeight(NavBarMetrics.barHeight);

  /// [preferredSize] on the Material path.
  Size get materialPreferredSize =>
      materialBuilder?.call(_materialBar()).preferredSize ??
      AppBar().preferredSize;

  // Only what the caller set: every style is left null for AppBarTheme.
  AppBar _materialBar([Widget? title]) => AppBar(
    title: materialTitle(title ?? this.title, subtitle),
    leading: leading,
    automaticallyImplyLeading: automaticallyImplyLeading,
    actions: actions,
  );

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState extends State<GlassNavigationBar> {
  ScrollNotificationObserverState? _observer;
  bool _scrolledUnder = false;

  /// Keeps the title's state (a focused field, say) across a switch between
  /// glass and Material.
  final GlobalKey _titleKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context);
    _observer?.addListener(_onScroll);
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll(ScrollNotification n) {
    if (n is! ScrollUpdateNotification || n.depth != 0) return;
    if (n.metrics.axis != Axis.vertical) return;
    final under = n.metrics.extentBefore > 0;
    if (under != _scrolledUnder) setState(() => _scrolledUnder = under);
  }

  @override
  Widget build(BuildContext context) => GlassModeBuilder(
    mode: widget.mode,
    builder: (context, effective) {
      final title = widget.title == null
          ? null
          : KeyedSubtree(key: _titleKey, child: widget.title!);
      if (effective == EffectiveGlassMode.material) {
        final bar = widget._materialBar(title);
        return widget.materialBuilder?.call(bar) ?? bar;
      }
      final pad = MediaQuery.paddingOf(context);
      final top = pad.top;
      return NavBarStatusStyle(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: GlassScrollEdge(
                visible: _scrolledUnder,
                style: widget.scrollEdgeStyle,
                height: top + NavBarMetrics.barHeight + 16,
              ),
            ),
            Padding(
              // The bar's content keeps to the horizontal safe area (a
              // landscape notch, a split view's floating sidebar).
              padding: EdgeInsets.only(
                top: top,
                left: pad.left,
                right: pad.right,
              ),
              child: NavBarContent(
                leading: widget.leading,
                automaticallyImplyLeading: widget.automaticallyImplyLeading,
                title: title,
                subtitle: widget.subtitle,
                actions: widget.actions,
                mode: widget.mode,
              ),
            ),
          ],
        ),
      );
    },
  );
}
