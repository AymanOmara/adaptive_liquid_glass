import 'package:flutter/widgets.dart';

import '../button/glass_control_size.dart';
import '../button/glass_control_size_scope.dart';
import 'bottom_action_bar_metrics.dart';
import 'glass_safe_area_bar.dart';

/// A sticky bottom action bar: the page's main actions pinned above the
/// home indicator while [child] scrolls under them (a checkout's "Pay",
/// a form's "Save", a product page's "Add to Bag").
///
/// ```dart
/// GlassBottomActionBar(
///   leading: const Text('Total  \$42'),
///   actions: [
///     GlassButton(
///       style: GlassButtonStyle.glassProminent,
///       onPressed: checkout,
///       child: const Text('Checkout'),
///     ),
///   ],
///   child: ListView(children: rows),
/// )
/// ```
///
/// Built on [GlassSafeAreaBar]: the bar sits inside the bottom safe area,
/// scroll views in [child] are inset clear of it, and scrolled content
/// fades into the page under it ([scrollEdgeEffect]). The [actions] share
/// the width left after [leading] equally and stretch to fill it; glass
/// buttons in the bar default to [GlassControlSize.large] unless they set
/// a size. The bar paints only what it is given, so the same layout serves
/// the Material path, where the buttons fall back themselves.
class GlassBottomActionBar extends StatelessWidget {
  /// The [actions] pinned to the bottom of [child].
  const GlassBottomActionBar({
    super.key,
    required this.actions,
    required this.child,
    this.leading,
    this.size = GlassControlSize.large,
    this.scrollEdgeEffect = true,
    this.backgroundColor,
  }) : assert(actions.length > 0, 'Give the bar at least one action.');

  /// The actions, usually one or two `GlassButton`s, laid out in a row
  /// at equal widths. Put the main action last.
  final List<Widget> actions;

  /// What the bar is pinned to; usually a scroll view.
  final Widget child;

  /// Optional content before the actions at its own width, such as a
  /// price or a summary.
  final Widget? leading;

  /// The default size of glass buttons in the bar.
  final GlassControlSize size;

  /// Whether scrolled content fades into the page under the bar, as
  /// iOS 26 does; see [GlassSafeAreaBar.scrollEdgeEffect].
  final bool scrollEdgeEffect;

  /// The page colour the scroll edge fades to; the theme's scaffold
  /// background by default.
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final row = <Widget>[
      if (leading != null) ...[
        leading!,
        const SizedBox(width: BottomActionBarMetrics.gap),
      ],
      for (var i = 0; i < actions.length; i++) ...[
        if (i > 0) const SizedBox(width: BottomActionBarMetrics.gap),
        Expanded(child: actions[i]),
      ],
    ];
    return GlassSafeAreaBar(
      edge: GlassSafeAreaEdge.bottom,
      scrollEdgeEffect: scrollEdgeEffect,
      backgroundColor: backgroundColor,
      bar: GlassControlSizeScope(
        size: size,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            BottomActionBarMetrics.edgeInset,
            BottomActionBarMetrics.topInset,
            BottomActionBarMetrics.edgeInset,
            BottomActionBarMetrics.bottomInset,
          ),
          child: Row(
            key: BottomActionBarMetrics.rowKey,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: row,
          ),
        ),
      ),
      child: child,
    );
  }
}
