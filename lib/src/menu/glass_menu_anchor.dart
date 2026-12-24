import 'package:flutter/physics.dart';
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;
import 'package:flutter/widgets.dart';

import '../core/cupertino_l10n.dart';
import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../layer/glass_layer.dart';
import '../layer/glass_layer_scope.dart';
import '../navigation/nav_bar_glass.dart';
import '../platform/glass_platform.dart';
import 'glass_menu_controller.dart';
import 'glass_menu_controller_host.dart';
import 'glass_menu_item.dart';
import 'glass_menu_panel.dart';
import 'glass_menu_placement.dart';
import 'menu_fit.dart';
import 'menu_metrics.dart';

/// Opens a glass menu of [items] from whatever [builder] draws; the
/// builder gets the callback that opens it.
///
/// While the menu is open it takes the opener's place, as SwiftUI's does
/// (the opener leaves the tree: hiding native glass is not possible). A
/// tap outside closes it; choosing an item closes it, then runs the item.
class GlassMenuAnchor extends StatefulWidget {
  /// Creates the anchor.
  const GlassMenuAnchor({
    super.key,
    required this.items,
    required this.builder,
    this.placement = GlassMenuPlacement.corner,
    this.mode,
    this.controller,
  });

  /// The menu's rows.
  final List<GlassMenuItem> items;

  /// Draws the opener; call the given callback to open the menu.
  final Widget Function(BuildContext context, VoidCallback open) builder;

  /// Where the menu opens.
  final GlassMenuPlacement placement;

  /// The rendering path.
  final GlassRenderMode? mode;

  /// External control; see [GlassMenuController].
  final GlassMenuController? controller;

  @override
  State<GlassMenuAnchor> createState() => _GlassMenuAnchorState();
}

class _GlassMenuAnchorState extends State<GlassMenuAnchor>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver
    implements GlassMenuControllerHost {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();

  /// The panel, to hit-test a gliding finger against.
  final GlobalKey<GlassMenuPanelState> _panel = GlobalKey();

  /// The row a glide highlights, if any.
  final ValueNotifier<int?> _highlighted = ValueNotifier(null);

  /// Whether a close is animating: gliding stops for it.
  bool _closing = false;

  /// [open] ran during the close: open again once it has ended.
  bool _reopen = false;

  // Created in initState: a lazy one first read in dispose would create
  // its ticker on a deactivated element.
  late final AnimationController _open;

  /// The opener's corner (or centre) the menu hangs from.
  Alignment _target = Alignment.topRight;

  /// The menu's matching point.
  Alignment _follower = Alignment.topRight;

  /// The opener's size, kept while the menu stands in for it.
  Size _openerSize = Size.zero;

  /// Where on screen the menu hangs from, down the page.
  double _anchorY = 0;

  /// How far a centred menu moves sideways to stay on screen.
  double _shift = 0;

  /// The overlay the menu is drawn in, on screen.
  Rect? _overlay;

  @override
  void initState() {
    super.initState();
    _open = AnimationController.unbounded(vsync: this);
    widget.controller?.attach(this);
    WidgetsBinding.instance.addObserver(this);
    GlassPlatform.instance.environment.addListener(_pathChanged);
  }

  /// Reduce Transparency turned on, say: the opener is rebuilt another way,
  /// possibly above the open menu, so the menu goes.
  void _pathChanged() {
    if (!mounted || !_portal.isShowing) return;
    // Not cancelled: a close under way is waiting for it.
    _open.stop(canceled: false);
    setState(_portal.hide);
  }

  @override
  void didChangeMetrics() {
    if (!_portal.isShowing) return;
    // A rotation or resize moves the opener: place the menu again once the
    // page has been laid out.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _portal.isShowing) setState(_place);
    });
  }

  @override
  void didUpdateWidget(covariant GlassMenuAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller?.detach(this);
      widget.controller?.attach(this);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GlassPlatform.instance.environment.removeListener(_pathChanged);
    widget.controller?.detach(this);
    _highlighted.dispose();
    _open.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// From the opener's point to the menu's.
  Offset get _offset => widget.placement == GlassMenuPlacement.centred
      ? Offset(_shift, -MenuMetrics.pickerOffset)
      : Offset.zero;

  /// Where the menu hangs from, for the opener as it is laid out now.
  void _place() {
    final box = context.findRenderObject()! as RenderBox;
    final centre = box.localToGlobal(box.size.center(Offset.zero));
    final screen = MediaQuery.sizeOf(context);
    _overlay = overlayRect(context);
    final bounds = (Offset.zero & screen).intersect(
      _overlay ?? Offset.zero & screen,
    );
    _shift = 0;
    if (widget.placement == GlassMenuPlacement.centred) {
      _target = Alignment.center;
      _follower = Alignment.topCenter;
      // An opener near a side would push the menu off screen.
      const half = MenuMetrics.width / 2;
      const margin = MenuMetrics.screenMargin;
      if (bounds.width >= MenuMetrics.width + 2 * margin) {
        final x = centre.dx.clamp(
          bounds.left + margin + half,
          bounds.right - margin - half,
        );
        _shift = x - centre.dx;
      }
    } else {
      final below = centre.dy < screen.height * 0.6;
      final x = centre.dx > bounds.center.dx ? 1.0 : -1.0;
      // The menu opens over the button, from the button's own corner.
      _target = _follower = Alignment(x, below ? -1 : 1);
    }
    _anchorY = box.localToGlobal(_target.alongSize(box.size)).dy + _offset.dy;
  }

  void _show() {
    _openerSize = (context.findRenderObject()! as RenderBox).size;
    _place();
    _highlighted.value = null;
    setState(_portal.show);
    if (_reduceMotion) {
      _open.value = 1;
    } else {
      _open.value = 0;
      _open.animateWith(SpringSimulation(MenuMetrics.open, 0, 1, 0));
    }
  }

  Future<void> _hide() async {
    _reopen = false;
    // A close under way is left to finish: restarting its animation would
    // strand the first caller, and with it the chosen item.
    if (!_portal.isShowing || _closing) return;
    _closing = true;
    _highlighted.value = null;
    if (!_reduceMotion) {
      await _open.animateTo(0, duration: MenuMetrics.close);
    }
    _closing = false;
    if (!mounted) return;
    setState(_portal.hide);
    if (_reopen) {
      _reopen = false;
      _show();
    }
  }

  Future<void> _choose(GlassMenuItem item) async {
    // The first choice wins; taps while it closes choose nothing.
    if (_closing) return;
    await _hide();
    item.onSelected?.call();
  }

  @override
  bool get isOpen => _portal.isShowing && !_closing;

  @override
  void open() {
    if (_closing) {
      _reopen = true;
    } else if (!_portal.isShowing) {
      _show();
    }
  }

  @override
  void close() => _hide();

  @override
  bool glideTo(Offset globalPosition) {
    if (!_portal.isShowing || _closing) return false;
    final panel = _panel.currentState;
    final box = _panel.currentContext?.findRenderObject();
    if (panel == null || box is! RenderBox || !box.hasSize) return false;
    final local = box.globalToLocal(globalPosition);
    final inside = (Offset.zero & box.size).contains(local);
    final index = inside ? panel.rowAt(globalPosition) : null;
    if (index != null && _highlighted.value != index) {
      HapticFeedback.selectionClick();
    }
    _highlighted.value = index;
    return inside;
  }

  @override
  bool endGlide() {
    final index = _highlighted.value;
    _highlighted.value = null;
    if (_closing || index == null) return false;
    _panel.currentState?.activateRow(index);
    return true;
  }

  @override
  void cancelGlide() => _highlighted.value = null;

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
    link: _link,
    child: OverlayPortal(
      controller: _portal,
      // The menu follows its anchor through a CompositedTransformFollower
      // and paints above the route's shared glass layer. Its local shader
      // layer below travels with the follower; native batching stays out.
      // Opened from a navigation bar, it is not drawn in the bar's material.
      overlayChildBuilder: (context) =>
          GlassLayerOptOut(child: NavBarGlassScope.none(child: _menu(context))),
      child: _portal.isShowing
          ? SizedBox.fromSize(size: _openerSize)
          : widget.builder(context, _show),
    ),
  );

  Widget _menu(BuildContext context) {
    final span = menuSpan(context, _overlay);
    final stack = Stack(
      children: [
        // Tapping outside closes the menu without reaching the page. For
        // assistive tech it is a labelled dismiss target, as a modal
        // barrier is.
        Positioned.fill(
          child: Semantics(
            label: cupertinoL10n(context).modalBarrierDismissLabel,
            onTap: _hide,
            onDismiss: _hide,
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onTap: _hide,
              child: const ColoredBox(color: GlassColors.transparent),
            ),
          ),
        ),
        // Positioned, so the follower is the menu's size.
        Positioned(
          left: 0,
          top: 0,
          child: CompositedTransformFollower(
            link: _link,
            targetAnchor: _target,
            followerAnchor: _follower,
            offset: _offset,
            child: MenuFit(
              top: span.top,
              bottom: span.bottom,
              anchor: _anchorY,
              alignmentY: _follower.y,
              child: AnimatedBuilder(
                animation: _open,
                builder: (context, child) => Opacity(
                  opacity: _open.value.clamp(0.0, 1.0),
                  child: Transform.scale(
                    scale: 0.3 + 0.7 * _open.value,
                    alignment: _follower,
                    child: child,
                  ),
                ),
                child: GlassLayerScope(
                  child: GlassMenuPanel(
                    key: _panel,
                    items: widget.items,
                    mode: widget.mode,
                    onChoose: _choose,
                    highlighted: _highlighted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    // Escape closes it, as a route's barrier does. The focus is taken only
    // when nothing has it, so a field being typed in keeps the keyboard.
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): _hide},
      child: Focus(autofocus: true, includeSemantics: false, child: stack),
    );
  }
}
