import 'dart:async' show Timer;
import 'dart:math' as math;
import 'dart:ui' show FragmentProgram, lerpDouble;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart'
    show
        Badge,
        NavigationBar,
        NavigationDestination,
        Theme,
        WidgetState,
        WidgetStateProperty;

import '../badge/glass_badge.dart';
import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_environment.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_system_colors.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../foreground/glass_foreground.dart';
import '../group/glass_content_fill.dart';
import '../group/glass_content_glyphs.dart';
import '../group/glass_fill_style.dart';
import '../group/glass_group.dart';
import '../group/glass_group_scope.dart';
import '../layer/glass_layer_anchor.dart';
import '../liquid_glass.dart';
import '../platform/glass_platform.dart';
import 'bar_glow.dart';
import 'bar_shadow.dart';
import 'capsule_clipper.dart';
import 'dispose_listener.dart';
import 'glass_material_tab_bar_style.dart';
import 'glass_search_tab_button.dart';
import 'glass_tab_bar_item.dart';
import 'glass_tab_bar_minimize_behavior.dart';
import 'glass_tab_bar_style.dart';
import 'hole_clipper.dart';
import 'native_system_tab_bar.dart';
import 'rim_fade.dart';
import 'tab_bar_edge_to_edge.dart';
import 'tab_bar_fill_scope.dart';
import 'tab_bar_ios27.dart';
import 'tab_bar_metrics.dart';
import 'tab_bar_minimize_controller.dart';
import 'tab_bar_minimize_scope.dart';
import 'tab_lens.dart';
import 'tab_lens_content.dart';
import 'tab_lens_program.dart';
import 'tab_vibrancy_program.dart';
import 'vibrancy_kind.dart';
import 'vibrant_blend.dart';

/// iOS 26's floating tab bar: a glass capsule with the selected tab on a
/// pill.
///
/// Pressing turns the pill into a clear glass lens that overhangs the bar
/// and magnifies the tabs under it in [tint]; dragging slides the
/// lens between tabs; letting go springs it to the nearest tab, shrinks it
/// back into the pill and calls [onSelected]. A tap is a short press.
///
/// ```dart
/// GlassTabBar(
///   items: const [
///     GlassTabBarItem(icon: CupertinoIcons.clock_fill, label: 'History'),
///     GlassTabBarItem(icon: CupertinoIcons.gear_solid, label: 'Settings'),
///   ],
///   selectedIndex: tab,
///   onSelected: (i) => setState(() => tab = i),
/// )
/// ```
///
/// Float it over the content (for example at the bottom of a `Stack`) and
/// leave room under the content for it, as iOS does. Tabs are [itemWidth]
/// wide, narrower when the bar would not fit the width it is given.
/// Unselected tabs take iOS's tab bar label colour, dark or light by what
/// is behind the glass.
/// Follows the reading direction; with Reduce Motion the lens and pill move
/// without animating.
///
/// On the Material path (Android by default) it is a Material 3
/// [NavigationBar] in the same floating capsule, or edge to edge with
/// [materialStyle].
class GlassTabBar extends StatefulWidget {
  /// Creates a glass tab bar.
  const GlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    Color? tint,
    @Deprecated('Use tint. Will be removed in 1.0.') Color? selectedColor,
    this.indicatorColor,
    this.glass,
    this.mode,
    this.itemWidth = 86.0,
    this.height = 62,
    this.enableFeedback = true,
    this.onSearch,
    this.searchLabel,
    this.materialStyle = GlassMaterialTabBarStyle.floating,
    this.minimizeBehavior = GlassTabBarMinimizeBehavior.automatic,
    this.style = GlassTabBarStyle.automatic,
    this.labelMaxTextScale,
  }) : assert(
         tint == null || selectedColor == null,
         'Pass tint only; selectedColor is its old name.',
       ),
       tint = tint ?? selectedColor,
       assert(items.length >= 2, 'A tab bar needs at least two tabs.');

  /// The tabs, in reading order.
  final List<GlassTabBarItem> items;

  /// The index of the selected tab.
  final int selectedIndex;

  /// Called with the index of the tab the user picked; the bar shows
  /// [selectedIndex] until the parent rebuilds it with the new one.
  final ValueChanged<int> onSelected;

  /// The selected tab's icon and label, and the tabs under the lens.
  /// Defaults to iOS 26's tab bar blue, measured from SwiftUI's `TabView`,
  /// or Material 3's colours on the Material path.
  final Color? tint;

  /// The old name of [tint].
  @Deprecated('Use tint. Will be removed in 1.0.')
  Color? get selectedColor => tint;

  /// The pill behind the selected tab at rest. Defaults to the fill
  /// iOS 26.4's tab bar draws (black at 7%, white at 14.5% in dark mode),
  /// or Material 3's indicator on the Material path.
  final Color? indicatorColor;

  /// The bar's glass. Defaults to the theme's default glass.
  final Glass? glass;

  /// The rendering path for the bar and its lens; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// The distance between neighbouring tabs at most (the selection pill is
  /// 7.98 wider, as on iOS). Tabs move closer evenly when the bar would not
  /// fit the width it is given.
  final double itemWidth;

  /// The bar's height.
  final double height;

  /// Whether dragging the lens onto another tab plays a selection haptic,
  /// as iOS does. The Material path follows Material's own feedback.
  final bool enableFeedback;

  /// Adds iOS 26's search tab (SwiftUI's `Tab(role: .search)`): a glass
  /// circle beside the bar, which then fills the rest of the width.
  /// Called when it is tapped; null shows none.
  final VoidCallback? onSearch;

  /// What assistive tech reads for the search tab. Defaults to the
  /// localized "Search".
  final String? searchLabel;

  /// How the bar sits on the Material path: in the floating capsule, or as
  /// Material 3's full-width bar. [GlassMaterialTabBarStyle.edgeToEdge]
  /// shows the search tab ([onSearch]) as a last destination. No effect on
  /// the glass paths.
  final GlassMaterialTabBarStyle materialStyle;

  /// Whether the bar shrinks to its selected tab as the page scrolls, as
  /// SwiftUI's `tabBarMinimizeBehavior`. Needs a [GlassScaffold] (it
  /// follows the scaffold's body); glass paths only.
  final GlassTabBarMinimizeBehavior minimizeBehavior;

  /// The bar's form on a wide screen; [GlassTabBarStyle.sidebarAdaptable]
  /// moves it to the top with a sidebar on an iPad, inside a
  /// [GlassScaffold] (SwiftUI `tabViewStyle(.sidebarAdaptable)`).
  final GlassTabBarStyle style;

  /// The largest text scale the tab labels (and badges) take. Null keeps
  /// each path's default: the floating bar pins its labels at 1, as iOS
  /// does (UIKit shows the Large Content Viewer instead), and Material's
  /// edge-to-edge bar follows the ambient text scaler. Raising it lets the
  /// floating bar's labels grow within its fixed [height]. On the Material
  /// path Flutter's `NavigationBar` never scales its labels past 1.3,
  /// whatever this allows.
  final double? labelMaxTextScale;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar>
    with TickerProviderStateMixin {
  /// The selection's centre in visual slots, left to right (the leftmost
  /// tab's centre is 0), so a width change keeps it put.
  late final AnimationController _x;

  /// 0 at rest (the pill), 1 while held (the lens); springs past both.
  late final AnimationController _press;

  /// How magnified the tabs under the lens are: 0 none, 1
  /// TabBarMetrics.magnifyX/Y. Springs up from each touch-down on its own
  /// (see TabBarMetrics.magnify), not with the lens's size, and stays up
  /// until the lens is gone.
  late final AnimationController _magnify;

  /// The pill fading in at a quick tap's new tab once its lens is gone
  /// (see TabBarMetrics.tapPillIn); 1 otherwise.
  late final AnimationController _pillIn;

  /// What is left of the pill inside iOS 27's rising lens (see
  /// TabBarIos27.pillLeave); 0 otherwise.
  late final AnimationController _pillLeave;

  static const Curve _pillInCurve = Interval(0.48, 1, curve: Curves.easeInOut);

  /// How much of the pill shows: it cross-fades with the bar's light, so the
  /// young lens reads as bright as the pill, evenly (iOS 26.4: no pill inside
  /// it, no flash as the light comes). A lens sent across (tap, press on
  /// another tab) leaves its pill faster, as it grows. iOS 27's pill fades
  /// on its own time.
  double get _pillOpacity {
    final gone = math.max(
      _light.value.clamp(0.0, 1.0),
      _press.value.clamp(0.0, 1.0) * _travelling.clamp(0.0, 1.0),
    );
    return math.max(
      (1 - gone) * _pillInCurve.transform(_pillIn.value),
      _pillLeave.value,
    );
  }

  /// The bar's growth around a held lens: 0 at rest, 1 grown (see
  /// TabBarMetrics.grow). Frozen when the finger lifts; it goes back once
  /// the lens settles, so a quick tap leaves the bar as it is.
  late final AnimationController _grow;

  /// 0 full, 1 shrunk to the selected tab (GlassTabBar.minimizeBehavior).
  late final AnimationController _min;
  TabBarMinimizeController? _minimizer;

  /// The bar's leading edge on screen, for the minimized circle's place.
  double _barLeft = 0;

  void _onMinimize() {
    final target =
        widget.minimizeBehavior == GlassTabBarMinimizeBehavior.onScrollDown &&
            (_minimizer?.minimized ?? false)
        ? 1.0
        : 0.0;
    // Minimizing would take a held bar from under the finger, leaving the
    // press without an end: it waits for the release.
    if (_held && target == 1) return;
    if (_reduceMotion) {
      _min.value = target;
      return;
    }
    _min.animateWith(
      SpringSimulation(
        TabBarMetrics.minimize,
        _min.value,
        target,
        _min.velocity,
      ),
    );
  }

  void _springGrow(double target) {
    if (_reduceMotion) {
      _grow.value = target;
    } else {
      _grow
          .animateWith(
            SpringSimulation(
              TabBarMetrics.grow,
              _grow.value,
              target,
              _grow.velocity,
            ),
          )
          .whenCompleteOrCancel(() {
            // A spring stops within its tolerance: land the bar on its
            // size.
            if (mounted &&
                !_grow.isAnimating &&
                (_grow.value - target).abs() < 0.01) {
              _grow.value = target;
            }
          });
    }
  }

  /// Whether the lens is up: from touch-down until it settles. A quick
  /// tap selects before the lens has visibly grown, and the new tab must
  /// not flash its tint under it.
  bool _lensUp = false;

  /// The lens settling into the pill, with the bar shrinking back.
  void _settle([SpringDescription? spring]) {
    _lensUp = false;
    _springPress(
      spring ?? (_ios27Lens ? TabBarIos27.release : TabBarMetrics.release),
      0,
    );
    _springGrow(0);
  }

  /// Drives [_x] towards the finger with a spring integrated every frame.
  /// Restarting a spring simulation on each touch (every ~4 frames) left
  /// the lens still for the restart frame: a visible stutter.
  late final Ticker _followTicker;
  double _followTarget = 0;
  double _followVelocity = 0;
  Duration _followLast = Duration.zero;

  /// The lens's velocity in slots per second, whatever drives it.
  double get _xVelocity => _followTicker.isActive
      ? _followVelocity
      : (_x.isAnimating ? _x.velocity : 0.0);

  bool get _xMoving => _followTicker.isActive || _x.isAnimating;

  /// 1 while the lens springs across to a tab (not following a finger),
  /// easing to 0 over its last tenth of a slot.
  double get _travelling {
    if (_followTicker.isActive || !_x.isAnimating) return 0;
    final left = (_xTarget - _x.value).abs();
    // A longer hop travels narrower: 1 for one tab, about 1.5 for two.
    final hop = math.pow(_xHop.clamp(0.0, 2.0), 0.6);
    return hop * (left / 0.1).clamp(0.0, 1.0);
  }

  /// Where [_x]'s spring is heading.
  double _xTarget = 0;

  /// How far (slots) [_x]'s spring set out to go.
  double _xHop = 0;

  /// The light on the bar: 0 at rest, 1 while the lens is held (lit around
  /// it, see BarGlow), 2 while it is dragged (a softer glow), as on iOS.
  late final AnimationController _light;

  /// Whether the held lens has been dragged since it was pressed.
  bool _dragging = false;

  void _springLight(SpringDescription spring, double target) {
    if (_reduceMotion) {
      _light.value = target;
    } else {
      _light.animateWith(
        SpringSimulation(spring, _light.value, target, _light.velocity),
      );
    }
  }

  /// Extra lens overhang per side from the sideways wobble, in points.
  final ValueNotifier<double> _wobble = ValueNotifier(0);
  late final Ticker _wobbleTicker;
  double _wobbleVelocity = 0;
  double _lastVelocity = 0;
  Duration _lastTick = Duration.zero;

  /// Whether the lens is drawn with the package's shader (fitted to iOS's
  /// tab lens); without shader support, or when [GlassTabBar.mode] asks for
  /// another path, it is the requested glass.
  bool _shaderLens = false;

  /// Whether the bar's glass is drawn by the shader, which then needs the
  /// bar's own shadow (BarShadow); UIKit draws native glass's.
  bool _shaderBar = false;

  /// Whether the lens looks and moves as on iOS 27.
  bool get _ios27Lens => _shaderBar && TabBarIos27.active;

  SpringDescription get _travel =>
      _ios27Lens ? TabBarIos27.travel : TabBarMetrics.travel;

  /// The speed (pt/s) the lens has got used to ([TabBarIos27.squashMemory]).
  double _usualSpeed = 0;

  /// Whether the bar resolves to native iOS glass.
  bool _nativeBar = false;

  /// Keeps the Flutter bar's state when it moves between the route-entrance
  /// position and [NativeSystemTabBar]'s fallback slot.
  final _flutterBarKey = GlobalKey();

  /// The bar's path: with the shader lens the bar is shader glass too, so
  /// the lens can refract it (native glass is invisible to the shader). An
  /// explicit [GlassTabBar.mode] wins.
  GlassRenderMode? get _barMode =>
      widget.mode ?? (_shaderLens ? GlassRenderMode.shader : null);

  /// Margin around the tab row in the lens content layer, so the lens
  /// (which outgrows the row) lies inside it.
  static const double _lensPad = 24;

  /// The reading direction the pill was last placed in.
  bool? _placedRtl;
  bool _held = false;

  /// The pressing pointer, whether it has lifted, and whether the press was
  /// taken away (the system cancelled it, or a scroll claimed it).
  int? _pointer;
  bool _lifted = false;
  bool _cancelled = false;

  /// Where the finger is, in visual slots.
  double _finger = 0;

  /// The tab under the finger as last announced by a haptic.
  int _fingerSlot = 0;

  int get _nearestSlot => _finger.round().clamp(0, _count - 1);

  /// The spacing of the tabs as last laid out.
  late double _itemWidth = widget.itemWidth;

  int get _count => widget.items.length;

  /// How much wider than the tab spacing the pill is, as last laid out.
  double _pillExtra = TabBarMetrics.pillExtra;

  double get _pillWidth => _itemWidth + _pillExtra;

  double get _rowWidth => _pillWidth + (_count - 1) * _itemWidth;

  double get _contentHeight => widget.height - TabBarMetrics.inset * 2;

  /// Kept for the same reason as [_reduceMotion].
  bool _rtl = false;

  /// Visual slot (left to right) of tab [index].
  int _slot(int index) => _rtl ? _count - 1 - index : index;

  double get _middle => (_count - 1) / 2;

  /// [dx] (pixels from the bar's left edge) in visual slots.
  double _toSlots(double dx) =>
      (dx - TabBarMetrics.inset - _pillWidth / 2) / _itemWidth;

  /// Where the lens heads for a finger at [finger] (visual slots).
  double _lensTarget(double finger) {
    final gain = _ios27Lens ? TabBarIos27.lensGain : TabBarMetrics.lensGain;
    final reach = gain * _middle + TabBarMetrics.lensReach / _itemWidth;
    return _middle + (gain * (finger - _middle)).clamp(-reach, reach);
  }

  /// Pixels from the row's left edge of visual slot position [slots].
  double _toPixels(double slots) => _pillWidth / 2 + slots * _itemWidth;

  /// The lens content's motion blur (logical px): its travel over a
  /// frame's exposure, from the follow or travel spring's velocity.
  double get _motionBlur {
    final v = _followTicker.isActive ? _followVelocity : _x.velocity;
    return (v.abs() * _itemWidth / 60 * TabBarMetrics.lensMotionBlur).clamp(
      0.0,
      TabBarMetrics.lensMotionBlurMax,
    );
  }

  /// Kept, not looked up: a press can be cancelled as the bar leaves the
  /// tree, when nothing can be looked up.
  bool _reduceMotion = false;

  void _springX(SpringDescription spring, double target) {
    final velocity = _xVelocity;
    _stopFollow();
    if (_reduceMotion) {
      _x.value = target;
    } else {
      _xTarget = target;
      _xHop = (target - _x.value).abs();
      _x.animateWith(SpringSimulation(spring, _x.value, target, velocity));
    }
  }

  /// Moves the follow spring's target; starts it, carrying the lens's
  /// current velocity, when it is not running.
  void _follow(double target) {
    _followTarget = target;
    if (_reduceMotion) {
      _x.value = target;
      return;
    }
    if (_followTicker.isActive) return;
    _followVelocity = _xVelocity;
    _x.stop();
    _followLast = Duration.zero;
    _followTicker.start();
  }

  void _stopFollow() {
    if (_followTicker.isActive) _followTicker.stop();
  }

  void _stepFollow(Duration elapsed) {
    // The first tick has no elapsed time; step a frame so the lens never
    // stands still.
    final dt = elapsed == Duration.zero
        ? 1 / 60
        : ((elapsed - _followLast).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _followLast = elapsed;
    final spring = TabBarMetrics.follow;
    final k = spring.stiffness / spring.mass;
    final c = spring.damping / spring.mass;
    const steps = 4;
    final h = dt / steps;
    var x = _x.value;
    for (var i = 0; i < steps; i++) {
      _followVelocity += (-k * (x - _followTarget) - c * _followVelocity) * h;
      x += _followVelocity * h;
    }
    _x.value = x;
  }

  void _springPress(SpringDescription spring, double target) {
    if (_reduceMotion) {
      _press.value = target;
    } else {
      _press
          .animateWith(
            SpringSimulation(spring, _press.value, target, _press.velocity),
          )
          .whenCompleteOrCancel(() {
            // A spring stops within its tolerance, not on the target; a
            // lens left a hair above zero would keep drawing (blurred and
            // refracted) over the pill. A settle cut off by another spring
            // leaves the lens to that one.
            if (mounted && !_held && target == 0 && !_press.isAnimating) {
              _press.value = 0;
            }
          });
    }
  }

  /// Integrates the wobble from the lens's acceleration each frame.
  void _stepWobble(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0 || dt > 0.1) {
      _lastVelocity = _xVelocity;
      return;
    }
    final velocity = _xVelocity;
    if (_ios27Lens) {
      _lastVelocity = velocity;
      _stepSquash(dt, velocity.abs() * _itemWidth);
      return;
    }
    // Only a dragged lens wobbles: SwiftUI's TabView (iOS 26.4) keeps a
    // lens travelling to a pressed tab at its height (Kept's wobble was
    // measured dragging).
    final acceleration = _dragging
        ? (velocity - _lastVelocity) / dt * _itemWidth
        : 0.0;
    _lastVelocity = velocity;
    final spring = TabBarMetrics.wobble;
    final k = spring.stiffness / spring.mass;
    final c = spring.damping / spring.mass;
    // Semi-implicit Euler in small steps for stability.
    const steps = 4;
    final h = dt / steps;
    var y = _wobble.value;
    for (var i = 0; i < steps; i++) {
      final a =
          -k * y -
          c * _wobbleVelocity -
          k * TabBarMetrics.wobbleGain * acceleration;
      _wobbleVelocity += a * h;
      y += _wobbleVelocity * h;
    }
    _wobble.value = y;
    if (!_held && !_xMoving && y.abs() < 0.01 && _wobbleVelocity.abs() < 0.01) {
      _wobble.value = 0;
      _wobbleVelocity = 0;
      _wobbleTicker.stop();
    }
  }

  /// Integrates the iOS 27 lens's stretch from its [speed] (pt/s) into
  /// [_wobble], as a share of its width ([TabBarIos27.squashGain]).
  void _stepSquash(double dt, double speed) {
    final spring = TabBarIos27.squash;
    final k = spring.stiffness / spring.mass;
    final c = spring.damping / spring.mass;
    const steps = 4;
    final h = dt / steps;
    var y = _wobble.value;
    for (var i = 0; i < steps; i++) {
      final memory = speed > _usualSpeed
          ? TabBarIos27.squashMemory
          : TabBarIos27.squashMemorySlowing;
      _usualSpeed += (speed - _usualSpeed) * h / memory;
      final stretch = TabBarIos27.squashGain * (speed - _usualSpeed);
      // Eases into its limit.
      final target =
          TabBarIos27.squashMax * _tanh(stretch / TabBarIos27.squashMax);
      _wobbleVelocity += (k * (target - y) - c * _wobbleVelocity) * h;
      y += _wobbleVelocity * h;
    }
    _wobble.value = y;
    if (!_held &&
        !_xMoving &&
        y.abs() < 0.001 &&
        _wobbleVelocity.abs() < 0.001) {
      _wobble.value = 0;
      _wobbleVelocity = 0;
      _usualSpeed = 0;
      _wobbleTicker.stop();
    }
  }

  static double _tanh(double x) {
    final e = math.exp(2 * x);
    return (e - 1) / (e + 1);
  }

  void _startWobble() {
    if (_reduceMotion || _wobbleTicker.isActive) return;
    _lastTick = Duration.zero;
    _lastVelocity = _xVelocity;
    _wobbleTicker.start();
  }

  // Created here, not lazily: one first read in dispose would create
  // its ticker on a deactivated element.
  @override
  void initState() {
    super.initState();
    _x = AnimationController.unbounded(vsync: this);
    _press = AnimationController.unbounded(vsync: this);
    _magnify = AnimationController.unbounded(vsync: this);
    _pillIn = AnimationController(
      vsync: this,
      value: 1,
      duration: TabBarMetrics.tapPillIn,
    );
    _pillLeave = AnimationController(vsync: this);
    _hold = AnimationController(vsync: this, duration: TabBarIos27.tapHold)
      ..addStatusListener((status) {
        // Once every spring has reached this frame, to settle from there.
        if (status.isCompleted) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _endHold());
        }
      });
    _grow = AnimationController.unbounded(vsync: this);
    _min = AnimationController.unbounded(vsync: this);
    _followTicker = createTicker(_stepFollow);
    _light = AnimationController.unbounded(vsync: this);
    _wobbleTicker = createTicker(_stepWobble);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _rtl = Directionality.of(context) == TextDirection.rtl;
    // Needs the reading direction, so not in initState; a direction change
    // re-places the pill too. Other changes (the glass turning dark) leave
    // a pill on its way to a tab alone.
    if (_placedRtl == null || (_placedRtl != _rtl && !_held)) _place();
    _placedRtl = _rtl;
    final m = TabBarMinimizeScope.maybeOf(context);
    if (m != _minimizer) {
      _minimizer?.removeListener(_onMinimize);
      _minimizer = m?..addListener(_onMinimize);
      _onMinimize();
    }
  }

  /// Puts the pill on the selected tab at once; a lens still travelling
  /// has arrived.
  void _place() {
    final slot = _slot(widget.selectedIndex).toDouble();
    if (_arrival != null) _arrival = slot;
    _x.value = slot;
  }

  @override
  void didUpdateWidget(GlassTabBar old) {
    super.didUpdateWidget(old);
    if (old.minimizeBehavior != widget.minimizeBehavior) _onMinimize();
    if (old.selectedIndex != widget.selectedIndex &&
        (_minimizer?.minimized ?? false)) {
      // Another tab's page has its own scroll position: the bar comes back
      // for it. After the frame, as the scaffold listens too.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _minimizer?.expand();
      });
    }
    if (_held) return;
    if (old.selectedIndex != widget.selectedIndex) {
      final slot = _slot(widget.selectedIndex).toDouble();
      // A released lens already heading there keeps its travel spring;
      // restarting it as a slide sent a tapped lens across too fast.
      if (!(_x.isAnimating && _xTarget == slot)) {
        // A lens waiting to arrive settles at the new tab instead.
        if (_arrival != null) _arrival = slot;
        _springX(TabBarMetrics.slide, slot);
      }
    } else if (old.items.length != widget.items.length) {
      _place();
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _dragLightTimer?.cancel();
    _reliftTimer?.cancel();
    _followTicker.dispose();
    _grow.dispose();
    _minimizer?.removeListener(_onMinimize);
    _min.dispose();
    _light.dispose();
    _magnify.dispose();
    _wobbleTicker.dispose();
    _wobble.dispose();
    _x.dispose();
    _press.dispose();
    _pillIn.dispose();
    _pillLeave.dispose();
    _hold.dispose();
    super.dispose();
  }

  void _down(DragDownDetails details) {
    // A lens already up keeps its magnification; a new one starts flat.
    if (!_lensUp && _press.value <= 0.05) _magnify.value = 0;
    if (_ios27Lens && !_reduceMotion) {
      final left = _pillOpacity;
      _pillLeave.value = left;
      _pillLeave.animateTo(0, duration: TabBarIos27.pillLeave * left);
    }
    _held = true;
    _lensUp = true;
    _finger = _toSlots(details.localPosition.dx);
    _fingerSlot = _nearestSlot;
    _cancelPendingRelease();
    _cancelRelift();
    _holdTimer?.cancel();
    _holdTimer = null;
    if (_ios27Lens) {
      _hold.forward(from: 0);
    } else {
      _holdTimer = Timer(TabBarMetrics.tapHold, () {
        _holdTimer = null;
        _endHold();
      });
    }
    _dragging = false;
    _dragLightTimer?.cancel();
    if (_reduceMotion) {
      _magnify.value = 1;
    } else {
      _magnify.animateWith(
        SpringSimulation(
          TabBarMetrics.magnify,
          _magnify.value,
          1,
          _magnify.velocity,
        ),
      );
    }
    _springLight(TabBarMetrics.light, 1);
    _springGrow(1);
    // The lens grows at the current selection and travels to the finger,
    // as iOS does (a tap on a far tab sends it across the bar). Sent
    // across, it pops up at once and, if still held when it arrives,
    // settles and lifts again (iOS 26.4).
    final target = _lensTarget(_finger);
    final travels = (target - _x.value).abs() > 0.5 && !_reduceMotion;
    final ios27 = _ios27Lens;
    _springPress(
      ios27
          ? TabBarIos27.press
          : travels
          ? TabBarMetrics.pop
          : TabBarMetrics.press,
      1,
    );
    _springX(_travel, target);
    if (travels && !ios27) {
      _reliftAt = target;
      _x.addListener(_reliftOnArrival);
    }
    _startWobble();
  }

  void _drag(DragUpdateDetails details) {
    if (_cancelRelift()) _springPress(TabBarMetrics.press, 1);
    _finger = _toSlots(details.localPosition.dx);
    _follow(_lensTarget(_finger));
    final slot = _nearestSlot;
    if (slot != _fingerSlot) {
      _fingerSlot = slot;
      if (widget.enableFeedback) HapticFeedback.selectionClick();
    }
    if (!_dragging) {
      _dragging = true;
      // iOS keeps the held light for a moment, then softens it.
      _dragLightTimer?.cancel();
      _dragLightTimer = Timer(TabBarMetrics.dragLightDelay, () {
        _dragLightTimer = null;
        if (mounted && _held && _dragging) {
          _springLight(TabBarMetrics.dragLight, 2);
        }
      });
    }
  }

  /// Softens the light TabBarMetrics.dragLightDelay into a drag.
  Timer? _dragLightTimer;

  void _release(double velocity) {
    _dragLightTimer?.cancel();
    _dragLightTimer = null;
    _held = false;
    _cancelRelift();
    // The bar stays as grown as it is until the lens settles.
    _grow.stop();
    _springLight(TabBarMetrics.lightOff, 0);
    // A quick tap's lens magnifies less (iOS: 1.14 on arrival, not 1.22).
    if (_young && !_reduceMotion) {
      _magnify.animateWith(
        SpringSimulation(
          TabBarMetrics.magnify,
          _magnify.value,
          TabBarMetrics.tapMagnify,
          _magnify.velocity,
        ),
      );
    }
    var slot = _nearestSlot;
    var index = _rtl ? _count - 1 - slot : slot;
    // A spacer takes no selection, nor does a press taken away: the lens
    // goes back to the selected tab.
    if (_cancelled || widget.items[index].isSpacer) {
      index = widget.selectedIndex;
      slot = _slot(index);
    }
    final travelling = (_x.value - slot).abs() > 0.15;
    _springX(travelling ? _travel : TabBarMetrics.slide, slot.toDouble());
    if (travelling && !_reduceMotion && !_young) {
      // iOS keeps a held lens until it arrives, then settles it into the
      // pill. A quick tap's lens settles at tapHold, still travelling.
      _arrival = slot.toDouble();
      _x.addListener(_settleOnArrival);
    } else if (_young) {
      // A quick tap's travelling lens lifts less than a held one.
      final ios27 = _ios27Lens;
      if (travelling && !_reduceMotion) {
        _springPress(
          ios27 ? TabBarIos27.press : TabBarMetrics.pop,
          ios27 ? TabBarIos27.tapLift : TabBarMetrics.tapLift,
        );
      }
      _shrink(() {
        // In place, the iOS 27 lens settles as a held one does.
        _settle(
          !ios27
              ? TabBarMetrics.tapSettle
              : travelling
              ? TabBarIos27.tapSettle
              : null,
        );
        if (travelling && !_reduceMotion) {
          if (ios27) {
            if (_x.isAnimating) _springX(TabBarIos27.tapTravel, _xTarget);
            // The tab shrinks back with the lens.
            _magnify.animateWith(
              SpringSimulation(
                TabBarIos27.tapSettle,
                _magnify.value,
                0,
                _magnify.velocity,
              ),
            );
          }
          _pillIn.forward(from: 0);
        }
      });
    } else {
      _shrink(_settle);
    }
    if (index != widget.selectedIndex) {
      widget.onSelected(index);
      // The parent owns the selection: if it kept the old one, the pill
      // and lens go back to it, so they never part from the tint.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_held && widget.selectedIndex != index) _reconcile();
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    // A minimize that arrived during the press.
    if (_minimizer?.minimized ?? false) _onMinimize();
  }

  /// Ends a press whose detector left the tree (the bar changed path under
  /// the finger), which reports no end; it selects nothing.
  void _dropPress() {
    if (!_held) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_held) return;
      _cancelled = true;
      _release(0);
    });
  }

  /// Springs the pill (settling any lens) back to [GlassTabBar.selectedIndex].
  void _reconcile() {
    _cancelPendingRelease();
    _settle();
    _springX(TabBarMetrics.slide, _slot(widget.selectedIndex).toDouble());
  }

  /// Runs out TabBarMetrics.tapHold after the last touch-down; null once
  /// the lens has been up that long.
  Timer? _holdTimer;

  /// iOS 27's hold (TabBarIos27.tapHold). It runs on the frames the lens
  /// grows on: a timer would run out during a slow frame (the tapped tab's
  /// page), and settle a lens that has not shown yet.
  late final AnimationController _hold;

  /// Whether the lens has been up for less than its hold: a finger lifting
  /// now makes a quick tap.
  bool get _young => _holdTimer != null || _hold.isAnimating;

  /// A quick tap's settle, waiting for the hold to end.
  VoidCallback? _pendingSettle;

  void _endHold() {
    final settle = _pendingSettle;
    _pendingSettle = null;
    if (mounted && !_held) settle?.call();
  }

  /// Where a released lens is travelling to; null when not waiting.
  double? _arrival;

  void _settleOnArrival() {
    final target = _arrival;
    if (target == null || (_x.value - target).abs() > 0.15) return;
    _arrival = null;
    _x.removeListener(_settleOnArrival);
    _shrink(_settle);
  }

  /// Where a popped, held lens is travelling to; null when not waiting.
  double? _reliftAt;

  /// Lifts the lens again TabBarMetrics.relift after it settled.
  Timer? _reliftTimer;

  void _reliftOnArrival() {
    final target = _reliftAt;
    if (target == null || (_x.value - target).abs() > 0.15) return;
    _reliftAt = null;
    _x.removeListener(_reliftOnArrival);
    if (!_held) return;
    _springPress(TabBarMetrics.arrive, 0);
    _reliftTimer = Timer(TabBarMetrics.relift, () {
      _reliftTimer = null;
      if (mounted && _held) _springPress(TabBarMetrics.press, 1);
    });
  }

  /// Stops a pending relift; true when the lens was settling for one.
  bool _cancelRelift() {
    _reliftAt = null;
    _x.removeListener(_reliftOnArrival);
    final timer = _reliftTimer;
    _reliftTimer = null;
    timer?.cancel();
    return timer != null;
  }

  void _cancelPendingRelease() {
    _arrival = null;
    _x.removeListener(_settleOnArrival);
    _pendingSettle = null;
  }

  /// Runs [settle] (the lens shrinking into the pill) now, or once the
  /// lens has been up for TabBarMetrics.tapHold.
  void _shrink(VoidCallback settle) {
    if (_reduceMotion || !_young) {
      settle();
    } else {
      _pendingSettle = settle;
    }
  }

  @override
  Widget build(BuildContext context) {
    assert(
      !widget.items[widget.selectedIndex].isSpacer,
      'A spacer cannot be the selected tab.',
    );
    return ValueListenableBuilder<GlassEnvironment>(
      valueListenable: GlassPlatform.instance.environment,
      builder: (context, _, _) => tabBarEdgeToEdge(context, widget)
          ? widget.labelMaxTextScale == null
                ? _materialBar(context)
                : MediaQuery.withClampedTextScaling(
                    maxScaleFactor: widget.labelMaxTextScale!,
                    child: Builder(builder: _materialBar),
                  )
          // iOS tab bar labels keep their size at any Dynamic Type setting.
          : MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxLabelScale,
              child: Builder(builder: _floatingBar),
            ),
    );
  }

  /// A label's line height at text scale 1.
  static final double _labelHeight =
      (TabBarMetrics.label.fontSize ?? 10) *
      (TabBarMetrics.label.height ?? 1.2);

  /// The floating bar's largest label scale: what is asked for, as far as
  /// the label fits under its icon in [GlassTabBar.height].
  double get _maxLabelScale {
    final room =
        _contentHeight - TabBarMetrics.iconSlot - TabBarMetrics.labelGap;
    return math.min(
      widget.labelMaxTextScale ?? TabBarMetrics.maxTextScale,
      math.max(1, room / _labelHeight),
    );
  }

  Widget _floatingBar(BuildContext context) {
    final onSearch = widget.onSearch;
    if (onSearch == null) return _sizedBar();
    // The search tab: the bar fills what the circle leaves.
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            // Nothing to fill in an unbounded width.
            width: constraints.hasBoundedWidth
                ? math.max(
                    0,
                    constraints.maxWidth -
                        GlassSearchTabButton.size -
                        GlassSearchTabButton.gap,
                  )
                : null,
            child: TabBarFillScope(child: _sizedBar()),
          ),
          const SizedBox(width: GlassSearchTabButton.gap),
          // The circle is the bar's material (UIKit draws both), with the
          // bar's shadow in shader mode.
          CustomPaint(
            painter: _searchShader(context) ? BarShadow.of(context) : null,
            child: withTabBarGlass(
              context,
              GlassSearchTabButton(
                onPressed: onSearch,
                semanticLabel:
                    widget.searchLabel ??
                    cupertinoL10n(context).searchTextFieldPlaceholderLabel,
                glass: widget.glass,
                mode: _barMode,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Whether the search circle is drawn by the shader (and so needs the
  /// bar's shadow). Resolved here: the bar's own flags are set while it
  /// lays out, after this circle is built.
  bool _searchShader(BuildContext context) {
    final environment = GlassPlatform.instance.environment.value;
    final requested = widget.mode ?? LiquidGlassTheme.of(context).defaultMode;
    final lens =
        environment.shaderSupported &&
        (widget.mode == null ||
            resolveGlassMode(
                  requested: requested,
                  environment: environment,
                  highContrast: MediaQuery.highContrastOf(context),
                  supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
                      .supportLiquidGlassOnAndroid,
                ) ==
                EffectiveGlassMode.shader);
    return resolveGlassMode(
          requested: widget.mode ?? (lens ? GlassRenderMode.shader : requested),
          environment: environment,
          highContrast: MediaQuery.highContrastOf(context),
          supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
              .supportLiquidGlassOnAndroid,
        ) ==
        EffectiveGlassMode.shader;
  }

  Widget _sizedBar() => LayoutBuilder(
    builder: (context, constraints) {
      final fills = TabBarFillScope.of(context);
      _pillExtra = fills
          ? TabBarMetrics.pillExtraFilled
          : TabBarMetrics.pillExtra;
      final fit =
          (constraints.maxWidth - TabBarMetrics.inset * 2 - _pillExtra) /
          _count;
      // Never below zero: a bar may be laid out before it has any width.
      _itemWidth = fit < widget.itemWidth || (fills && fit.isFinite)
          ? math.max(0, fit)
          : widget.itemWidth;
      return ValueListenableBuilder<GlassEnvironment>(
        valueListenable: GlassPlatform.instance.environment,
        builder: (context, environment, _) {
          final mode = resolveGlassMode(
            requested: widget.mode ?? LiquidGlassTheme.of(context).defaultMode,
            environment: environment,
            highContrast: MediaQuery.highContrastOf(context),
            supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
                .supportLiquidGlassOnAndroid,
          );
          // A bar asked for another path (native) keeps a lens of that
          // path: the shader cannot see native glass, so a shader lens
          // over it drew black.
          _shaderLens =
              environment.shaderSupported &&
              (widget.mode == null || mode == EffectiveGlassMode.shader);
          if (_shaderLens) TabLensProgram.instance.load();
          final barMode = resolveGlassMode(
            requested: _barMode ?? LiquidGlassTheme.of(context).defaultMode,
            environment: environment,
            highContrast: MediaQuery.highContrastOf(context),
            supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
                .supportLiquidGlassOnAndroid,
          );
          _shaderBar = barMode == EffectiveGlassMode.shader;
          _nativeBar = barMode == EffectiveGlassMode.native;
          return mode == EffectiveGlassMode.material
              ? _materialBar(context)
              : _glassBar(context, constraints);
        },
      );
    },
  );

  /// Material 3's navigation bar, floating in the same capsule or edge to
  /// edge.
  Widget _materialBar(BuildContext context) {
    final selected = widget.tint;
    final label = Theme.of(context).textTheme.labelMedium;
    final onSearch = widget.onSearch;
    final edgeToEdge =
        widget.materialStyle == GlassMaterialTabBarStyle.edgeToEdge;
    final bar = NavigationBar(
      height: widget.height,
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: (i) =>
          i < _count || onSearch == null ? widget.onSelected(i) : onSearch(),
      indicatorColor: widget.indicatorColor,
      labelTextStyle: selected == null
          ? null
          : WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? label?.copyWith(color: selected) ??
                        TextStyle(color: selected)
                  : null,
            ),
      destinations: [
        for (final item in widget.items)
          if (item.isSpacer)
            const ExcludeSemantics(child: SizedBox.shrink())
          else
            NavigationDestination(
              icon: _materialBadge(item, item.iconFor(selected: false)),
              selectedIcon: _materialBadge(
                item,
                selected == null
                    ? item.iconFor(selected: true)
                    : IconTheme.merge(
                        data: IconThemeData(color: selected),
                        child: item.iconFor(selected: true),
                      ),
              ),
              label: item.label,
            ),
        if (edgeToEdge && onSearch != null)
          NavigationDestination(
            icon: const Icon(CupertinoIcons.search),
            label:
                widget.searchLabel ??
                cupertinoL10n(context).searchTextFieldPlaceholderLabel,
          ),
      ],
    );
    // NavigationBar pads itself by the whole safe area; a bottom bar never
    // takes the status bar's. Edge to edge keeps the bottom inset inside.
    if (edgeToEdge) {
      return MediaQuery.removePadding(
        context: context,
        removeTop: true,
        child: bar,
      );
    }
    return SizedBox(
      width: _rowWidth + TabBarMetrics.inset * 2,
      child: ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        // Floating above the bottom edge, so no safe-area padding.
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          removeBottom: true,
          child: bar,
        ),
      ),
    );
  }

  static Widget _materialBadge(GlassTabBarItem item, Widget icon) =>
      switch (item.badge) {
        null => icon,
        '' => Badge(child: icon),
        final text => Badge(label: Text(text), child: icon),
      };

  Widget _glassBar(BuildContext context, BoxConstraints constraints) {
    final routeAnimation = ModalRoute.of(context)?.animation;
    if (_nativeBar && routeAnimation != null) {
      // A temporary route transform must not permanently reject the native
      // control's window-aligned layout. Attach it after the entrance settles.
      return AnimatedBuilder(
        animation: routeAnimation,
        builder: (context, _) =>
            routeAnimation.status == AnimationStatus.completed
            ? _resolvedGlassBar(context, constraints)
            : _flutterGlassBar(context),
      );
    }
    return _resolvedGlassBar(context, constraints);
  }

  Widget _resolvedGlassBar(BuildContext context, BoxConstraints constraints) {
    final nativeWidth = (_rowWidth + TabBarMetrics.inset * 2).roundToDouble();
    final environment = GlassPlatform.instance.environment.value;
    // UIKit owns the complete stock bar only when it can honor the requested
    // layout and content. Custom Flutter icons, materials and accessories keep
    // the existing renderer, as do reduced motion and adapted/wide layouts.
    final nativeItems = nativeTabItems(widget.items);
    if (_nativeBar &&
        supportsNativeTabGestures &&
        constraints.constrainWidth(nativeWidth) == nativeWidth &&
        constraints.constrainHeight(widget.height) == widget.height &&
        environment.platform == TargetPlatform.iOS &&
        (environment.iosMajorVersion ?? 0) >= 26 &&
        nativeItems != null &&
        nativeItems.length >= 2 &&
        nativeItems.length <= 4 &&
        widget.height == 62 &&
        widget.itemWidth == 86 &&
        _itemWidth == 86 &&
        (widget.glass ?? LiquidGlassTheme.of(context).defaultGlass) ==
            Glass.regular &&
        widget.indicatorColor == null &&
        widget.onSearch == null &&
        widget.enableFeedback &&
        widget.labelMaxTextScale == null &&
        widget.style == GlassTabBarStyle.automatic &&
        widget.minimizeBehavior != GlassTabBarMinimizeBehavior.onScrollDown &&
        !TabBarFillScope.of(context) &&
        !_reduceMotion &&
        MediaQuery.sizeOf(context).width < 600 &&
        MediaQuery.viewInsetsOf(context).bottom == 0) {
      return NativeSystemTabBar(
        items: nativeItems,
        selectedIndex: widget.selectedIndex,
        onSelected: widget.onSelected,
        tint: widget.tint == null
            ? null
            : CupertinoDynamicColor.resolve(widget.tint!, context),
        dark: GlassGroupScope.brightnessOf(context) == Brightness.dark,
        width: nativeWidth,
        height: widget.height,
        fallback: _flutterGlassBar(context),
      );
    }
    return _flutterGlassBar(context);
  }

  Widget _flutterGlassBar(BuildContext context) =>
      KeyedSubtree(key: _flutterBarKey, child: _flutterGlassBarBody(context));

  Widget _flutterGlassBarBody(BuildContext context) {
    final selected = CupertinoDynamicColor.resolve(
      widget.tint ?? TabBarIos27.selected,
      context,
    );
    final indicator = CupertinoDynamicColor.resolve(
      widget.indicatorColor ?? GlassColors.tabBarPill,
      context,
    );
    final full = Semantics(
      container: true,
      explicitChildNodes: true,
      child: DisposeListener(
        onDispose: _dropPress,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onPanDown: _down,
          onPanUpdate: _drag,
          onPanEnd: (d) => _release(d.velocity.pixelsPerSecond.dx),
          onPanCancel: () {
            // A tap in a scroll view ends here too, with the finger lifted;
            // a scroll claiming the press does not.
            _cancelled |= !_lifted;
            _release(0);
          },
          // Under the detector, so it hears the pointer first.
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              if (_held) return;
              _pointer = event.pointer;
              _lifted = _cancelled = false;
            },
            onPointerUp: (event) {
              if (event.pointer == _pointer) _lifted = true;
            },
            onPointerCancel: (event) {
              if (event.pointer == _pointer) _cancelled = true;
            },
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _x,
                _press,
                _grow,
                _wobble,
                _light,
                _magnify,
                _pillIn,
                _pillLeave,
              ]),
              builder: (context, _) => _bar(_press.value, selected, indicator),
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: _min,
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          final box = context.findRenderObject();
          if (box is RenderBox && box.attached) {
            _barLeft = box.localToGlobal(Offset.zero).dx;
          }
        });
        final m = _min.value;
        return m <= 0.001 ? full : _minimized(m, selected);
      },
    );
  }

  /// The bar shrinking into a circle that holds the selected tab's icon
  /// (GlassTabBarMinimizeBehavior.onScrollDown): its glass draws in from
  /// the bar's bounds, the other tabs and the labels fade, and the
  /// selected icon moves into the circle. A tap on the circle expands it.
  Widget _minimized(double m, Color selected) {
    _startTabs();
    final width = _rowWidth + TabBarMetrics.inset * 2;
    final height = widget.height;
    final screen = MediaQuery.sizeOf(context).width;
    // At iOS's place on the screen, kept within the bar (on a wide screen
    // the bar's leading end), where it can take a tap.
    const r = TabBarMetrics.minimizedSize / 2;
    final cx =
        (_rtl
                ? screen - TabBarMetrics.minimizedCentre - _barLeft
                : TabBarMetrics.minimizedCentre - _barLeft)
            .clamp(r, width - r);
    final circle = Rect.fromCenter(
      center: Offset(cx, height / 2),
      width: TabBarMetrics.minimizedSize,
      height: TabBarMetrics.minimizedSize,
    );
    final glass = Rect.lerp(Offset.zero & Size(width, height), circle, m)!;
    final sel = widget.selectedIndex;
    final labelHeight = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: _maxLabelScale)
        .scale(_labelHeight);
    final column =
        TabBarMetrics.iconSlot + TabBarMetrics.labelGap + labelHeight;
    final iconStart = Offset(
      TabBarMetrics.inset + _toPixels(_slot(sel).toDouble()),
      TabBarMetrics.inset +
          (_contentHeight - column) / 2 +
          TabBarMetrics.iconDrop +
          TabBarMetrics.iconSize / 2,
    );
    final fade = (1 - m * 2).clamp(0.0, 1.0);
    return Semantics(
      button: true,
      label: widget.items[sel].label,
      onTap: () => _minimizer?.expand(),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fromRect(
              rect: glass,
              child: CustomPaint(
                painter: _shaderBar ? BarShadow.of(context) : null,
                child: withTabBarGlass(
                  context,
                  // The circle keeps the bar's material, not a smaller
                  // shape's (iOS 26.4: the same frosted white).
                  sizeScale: glass.shortestSide / height,
                  GlassGroup(
                    mode: _barMode,
                    child: LiquidGlass(
                      glass: widget.glass,
                      mode: _barMode,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            if (fade > 0)
              Positioned(
                left: TabBarMetrics.inset,
                top: TabBarMetrics.inset,
                width: _rowWidth,
                height: _contentHeight,
                child: GlassLayerContent(
                  enabled: _shaderBar,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: fade,
                      child: _row(
                        (i) => i == sel ? selected : null,
                        semantics: false,
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fromRect(
              rect: Rect.fromCenter(
                center: Offset.lerp(iconStart, circle.center, m)!,
                width: TabBarMetrics.iconSize,
                height: TabBarMetrics.iconSize,
              ),
              child: GlassLayerContent(
                enabled: _shaderBar,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (1 - fade).clamp(0.0, 1.0),
                    child: _icon(widget.items[sel], true, selected),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: circle,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTap: () => _minimizer?.expand(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(double p, Color selected, Color indicator) {
    _startTabs();
    // p springs past 0 and 1; the lens shows only while it is above 0,
    // but the pill and lens sizes follow p itself (the pill squashes).
    final t = p.clamp(0.0, 1.0);
    // Only a lens that is held, not yet settled or still visibly grown is
    // drawn: a release spring rebounds a hair above zero, and a hair-thin
    // lens would still refract a ghost of the tabs over the pill.
    // (The release spring's second rebound peaks near 0.016.)
    // The iOS 27 lens rises out of the pill: on the touch itself there is
    // only the pill.
    final ios27Lens = _ios27Lens;
    final lensShown = (!ios27Lens && (_held || _lensUp)) || p > 0.05;
    final lensContent =
        _shaderLens && TabLensProgram.instance.program.value != null;
    // Native glass draws a frame or two after Flutter, so the native lens
    // (glass, tint and hole alike) leads by its velocity over that latency.
    final x =
        _toPixels(_x.value) +
        (_shaderLens
            ? 0.0
            : (_followTicker.isActive
                      ? _followVelocity * TabBarMetrics.nativeLensLead
                      : _xVelocity * TabBarMetrics.nativeLensTravelLead) *
                  _itemWidth);
    // The wobble belongs to the held lens: it fades with it and never
    // reaches the pill.
    final wobble = ios27Lens ? 0.0 : _wobble.value * t;
    final squash = ios27Lens ? _wobble.value : 0.0;
    // 0 held, 1 dragged (the bar's light goes from 1 to 2).
    final dragged = (_light.value - 1).clamp(0.0, 1.0);
    final lensDark = GlassGroupScope.brightnessOf(context) == Brightness.dark;
    final lensGrowX = ios27Lens
        ? TabBarIos27.lensGrowX
        : TabBarMetrics.lensGrowX;
    // Only iOS 26's lens is shorter while dragged.
    final lensGrowY = ios27Lens
        ? TabBarIos27.lensGrowY
        : TabBarMetrics.lensGrowY - TabBarMetrics.lensDragDropY * dragged;
    // The iOS 27 lens narrows as it settles but never gets shorter than the
    // pill.
    final growP = ios27Lens ? math.max(p, 0.0) : p;
    final lens = Rect.fromCenter(
      center: Offset(x, _contentHeight / 2),
      width: ios27Lens
          ? (_pillWidth + lensGrowX * p) * (1 + squash)
          : _pillWidth +
                lensGrowX * p -
                TabBarMetrics.lensTravelNarrow * _travelling * t,
      height:
          (_contentHeight + lensGrowY * growP + wobble * 2) /
          (1 + TabBarIos27.squashFlatten * squash),
    );
    // iOS's light tab lens casts a shadow, and iOS 27's has a dark outline;
    // UIKit's clear glass has neither, and the shader's shadow, full at the
    // outline, read too dark beside it. iOS 27's is drawn over the lens glass
    // (outside its shape), which would bend the outline into a ring inside it.
    final lensShadow = Positioned.fromRect(
      key: const ValueKey('lensShadow'),
      rect: lens.shift(const Offset(TabBarMetrics.inset, TabBarMetrics.inset)),
      child: GlassLayerContent(
        enabled: _shaderBar,
        child: IgnorePointer(
          child: CustomPaint(
            painter: BarShadow.lens(dark: lensDark, ios27: ios27Lens, lift: t),
          ),
        ),
      ),
    );
    // The bar grows on its own spring, not the lens's (see _grow).
    final g = _grow.value;
    final lean = TabBarMetrics.growLean * (x - _rowWidth / 2) * g;
    final growX = TabBarMetrics.growX * g;
    final growY = TabBarMetrics.growY * g;
    _rowGrow = Offset(
      1 + 2 * growX / (_rowWidth + 2 * TabBarMetrics.inset),
      1 + 2 * growY / (_contentHeight + 2 * TabBarMetrics.inset),
    );
    // The bar's glass reaches past the row by the inset plus its growth.
    final glowInsetX = TabBarMetrics.inset + growX;
    final glowInsetY = TabBarMetrics.inset + growY;
    // The glow follows the lens, held or dragged; a drag softens it
    // (SwiftUI's `TabView`, iOS 26.4, over black: about 50 by the lens and
    // 30 away while held, 45 and 35 mid-drag).
    final light = _light.value;
    final glow =
        light.clamp(0.0, 1.0) *
        (1 - TabBarMetrics.dragGlowDrop * (light - 1).clamp(0.0, 1.0));
    final glowPeak = ios27Lens && lensDark
        ? TabBarIos27.darkGlow
        : TabBarMetrics.glow;
    // Until the iOS 27 lens has risen out of the pill the tint stays with the
    // pill, though a quick tap has already selected another tab.
    final tinted = ios27Lens && (_held || _lensUp)
        ? _slot(_x.value.round().clamp(0, _count - 1))
        : widget.selectedIndex;
    final baseRow = ClipPath(
      clipper: HoleClipper(lensShown ? lens : null),
      child: _row(
        // Gated like the lens, not on p == 0: the settling spring crosses
        // zero several times and would flicker the tint off and on.
        (i) => !lensShown && i == tinted ? selected : null,
        semantics: true,
        vibrantTint: true,
        // The lens's hole is a Flutter clip, which native glass cannot see.
        nativeGlyphs: !lensShown,
      ),
    );
    final m = _magnify.value.clamp(0.0, 1.0);
    final magnify = Offset(
      lerpDouble(1, TabBarMetrics.magnifyX, m)!,
      lerpDouble(1, TabBarMetrics.magnifyY, m)!,
    );
    return SizedBox(
      width: _rowWidth + TabBarMetrics.inset * 2,
      height: widget.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -growX + lean,
            right: -growX - lean,
            top: -growY,
            bottom: -growY,
            child: CustomPaint(
              painter: _shaderBar ? BarShadow.of(context) : null,
              child: withTabBarGlass(
                context,
                light: _light.value,
                GlassGroup(
                  mode: _barMode,
                  child: LiquidGlass(
                    glass: widget.glass,
                    mode: _barMode,
                    child: Center(
                      child: SizedBox(
                        width: _rowWidth,
                        height: _contentHeight,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Keyed: the glow and the lens copy come and go
                            // on every tap, and must not shift the pill and
                            // the tabs onto other elements (rebuilding every
                            // tab, its text and its vibrancy from nothing).
                            if (glow > 0)
                              Positioned(
                                key: const ValueKey('glow'),
                                left: -glowInsetX,
                                top: -glowInsetY,
                                width: _rowWidth + glowInsetX * 2,
                                height: _contentHeight + glowInsetY * 2,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    _contentHeight / 2 + glowInsetY,
                                  ),
                                  // Native glass is a flat veil that takes
                                  // up what lies under it: the glow stops at
                                  // the lens, or the lens reads far too
                                  // bright.
                                  child: ClipPath(
                                    clipper: HoleClipper(
                                      _shaderLens || !lensShown
                                          ? null
                                          : lens.shift(
                                              Offset(glowInsetX, glowInsetY),
                                            ),
                                    ),
                                    child: CustomPaint(
                                      painter: BarGlow(
                                        centre: Offset(
                                          x + glowInsetX,
                                          _contentHeight / 2 + glowInsetY,
                                        ),
                                        opacity: glowPeak * glow,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            // The pill grows with the lens (see
                            // _pillOpacity).
                            Positioned.fromRect(
                              key: const ValueKey('pill'),
                              rect: lens,
                              child: _pill(indicator, _pillOpacity),
                            ),
                            // Under a held lens the row has a hole filled by a
                            // magnified, tinted copy. Without the content
                            // shader both lie beneath the lens, so its glass
                            // refracts them (bending them at its rim). Native
                            // glass smeared that copy into a blue halo, so a
                            // native lens shows only the sharp copy above it.
                            if (!lensContent)
                              KeyedSubtree(
                                key: const ValueKey('row'),
                                child: baseRow,
                              ),
                            if (lensShown && !lensContent && _shaderLens)
                              ClipPath(
                                key: const ValueKey('lensRow'),
                                // The shader lens bends the whole copy.
                                clipper: CapsuleClipper(lens),
                                child: _row(
                                  (_) => selected,
                                  semantics: false,
                                  scale: magnify,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (lensShown && !lensDark && !ios27Lens) lensShadow,
          // The native lens stays mounted, empty while hidden: creating its
          // UIKit view on each press showed the lens frames after iOS's, and
          // cancelled the held touch. The key keeps it when the shadow above
          // comes and goes.
          if (lensShown || !_shaderLens)
            Positioned.fromRect(
              key: const ValueKey('lens'),
              rect: lensShown
                  ? lens.shift(
                      const Offset(TabBarMetrics.inset, TabBarMetrics.inset),
                    )
                  : Rect.fromCenter(
                      center: lens.center.translate(
                        TabBarMetrics.inset,
                        TabBarMetrics.inset,
                      ),
                      width: 0,
                      height: 0,
                    ),
              child: _shaderLens
                  ? withTabLens(
                      context,
                      // iOS 26 keeps a held lens fully glass while it settles
                      // on arrival and lifts again; iOS 27's bends as it
                      // rises.
                      bend: _held && !ios27Lens ? 1 : t,
                      overhang: -(lens.top + TabBarMetrics.inset),
                      const GlassGroup(
                        mode: GlassRenderMode.shader,
                        child: LiquidGlass(
                          glass: Glass.clear,
                          mode: GlassRenderMode.shader,
                          child: SizedBox.expand(),
                        ),
                      ),
                    )
                  : GlassGroup(
                      mode: widget.mode,
                      child: LiquidGlass(
                        glass: _nativeLensGlass(light),
                        mode: widget.mode,
                        child: _nativeLensBands(
                          top: -(lens.top + TabBarMetrics.inset + growY),
                          bottom:
                              lens.bottom +
                              TabBarMetrics.inset -
                              widget.height -
                              growY,
                        ),
                      ),
                    ),
            ),
          if (lensShown && ios27Lens) lensShadow,
          // With the content shader the tabs lie over the lens glass, which
          // refracts only the bar and the page behind them (iOS's lens never
          // shows the plain tabs).
          // Keyed, as the lens and its shadow come and go before them on
          // every tap (see the bar's own stack).
          if (lensContent)
            Positioned(
              key: const ValueKey('row'),
              left: TabBarMetrics.inset + lean,
              top: TabBarMetrics.inset,
              width: _rowWidth,
              height: _contentHeight,
              child: GlassLayerContent(enabled: _shaderBar, child: baseRow),
            ),
          // With the content shader the tinted tabs lie over the lens glass,
          // refracted on their own, so the glass brightens only what is
          // behind them (as iOS does).
          if (lensShown && lensContent)
            Positioned(
              key: const ValueKey('lensRow'),
              left: TabBarMetrics.inset + lean - _lensPad,
              top: TabBarMetrics.inset - _lensPad,
              width: _rowWidth + _lensPad * 2,
              height: _contentHeight + _lensPad * 2,
              child: GlassLayerContent(
                enabled: _shaderBar,
                child: TabLensContent(
                  box: Size(
                    _rowWidth + _lensPad * 2,
                    _contentHeight + _lensPad * 2,
                  ),
                  lens: lens.shift(Offset(_lensPad - lean, _lensPad)),
                  motion: _motionBlur,
                  vibrant: ios27Lens,
                  dark: lensDark,
                  fallback: const SizedBox.shrink(),
                  child: ColoredBox(
                    // Keeps the filter's layer the size of the box.
                    color: GlassColors.invisible,
                    child: Padding(
                      padding: const EdgeInsets.all(_lensPad),
                      child: _row(
                        (_) => selected,
                        semantics: false,
                        scale: magnify,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          // Native clear glass refracts and blurs the copy beneath it; iOS's
          // lens keeps its middle sharp and bends only the rim, so a sharp
          // copy goes on top, faded out towards the rim. (The shader lens
          // keeps the middle sharp itself.)
          if (lensShown && !_shaderLens)
            Positioned.fromRect(
              key: const ValueKey('nativeLensRow'),
              rect: lens.shift(
                const Offset(TabBarMetrics.inset, TabBarMetrics.inset),
              ),
              child: IgnorePointer(
                child: RimFade(
                  rim: TabBarMetrics.lensRim,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(lens.height / 2),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: -lens.left,
                          top: -lens.top,
                          width: _rowWidth,
                          height: _contentHeight,
                          child: _row(
                            (_) => selected,
                            semantics: false,
                            scale: magnify,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The native lens's glass: clear, shaded in dark mode as the bar's
  /// [light] fades and while dragged (see TabBarMetrics.nativeLensShade,
  /// TabBarMetrics.nativeLensDragShade).
  /// The native lens's overhang, [top] and [bottom] high past the bar:
  /// iOS's lens refracts only the bar there, darker than UIKit's clear
  /// glass reads over the page. In dark mode, also its brighter rim.
  Widget _nativeLensBands({required double top, required double bottom}) {
    final dark = GlassGroupScope.brightnessOf(context) == Brightness.dark;
    final opacity = dark
        ? TabBarMetrics.nativeLensBandShadeDark
        : TabBarMetrics.nativeLensBandShade;
    // iOS's lens squeezes the bar too: its edge shows this far further in.
    Widget band(double h) => SizedBox(
      height: h > 0 ? h + TabBarMetrics.nativeLensBandInset : 0,
      child: GlassContentFill(
        style: GlassFillStyle.darken,
        opacity: opacity,
        child: const SizedBox.expand(),
      ),
    );
    final bands = Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [band(top), band(bottom)],
    );
    if (!dark) return bands;
    // iOS's dark lens has a bright rim, near twice UIKit's.
    return Stack(
      children: [
        Positioned.fill(child: bands),
        const Positioned.fill(
          child: GlassContentFill(
            style: GlassFillStyle.lightenRim,
            opacity: TabBarMetrics.nativeLensRimDark,
            child: SizedBox.expand(),
          ),
        ),
      ],
    );
  }

  Glass _nativeLensGlass(double light) {
    final shade = math.max(
      TabBarMetrics.nativeLensShade * (1 - light.clamp(0.0, 1.0)),
      TabBarMetrics.nativeLensDragShade * (light - 1).clamp(0.0, 1.0),
    );
    if (GlassGroupScope.brightnessOf(context) != Brightness.dark) {
      return Glass.clear.tint(
        GlassColors.black.withValues(alpha: TabBarMetrics.nativeLensLightShade),
      );
    }
    if (shade < 0.01) return Glass.clear;
    return Glass.clear.tint(GlassColors.black.withValues(alpha: shade));
  }

  /// The tabs; [colorOf] null leaves a tab to the tab bar's label colour.
  // The selected pill. Over shader glass with the default colour it darkens
  // the glass as iOS's does (more where the glass is darker), so it is
  // drawn as coverage for the vibrancy shader.
  Widget _pill(Color indicator, double opacity) {
    final plain = Opacity(
      opacity: opacity,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: indicator,
        ),
      ),
    );
    if (widget.indicatorColor != null) return plain;
    // Native glass draws the pill as its own content, vibrant as iOS's.
    if (_nativeBar) {
      final dark = GlassGroupScope.brightnessOf(context) == Brightness.dark;
      return GlassContentFill(
        style: dark && !TabBarIos27.active
            ? TabBarMetrics.nativePillStyleDark
            : TabBarMetrics.nativePillStyle,
        opacity:
            opacity *
            switch ((dark, TabBarIos27.active)) {
              (true, true) => TabBarIos27.nativePillOpacityDark,
              (true, false) => TabBarMetrics.nativePillOpacityDark,
              (false, _) => TabBarMetrics.nativePillOpacity,
            },
      );
    }
    if (!_shaderBar) return plain;
    TabVibrancyProgram.instance.load();
    return ValueListenableBuilder<FragmentProgram?>(
      valueListenable: TabVibrancyProgram.instance.program,
      builder: (context, program, _) => program == null
          ? plain
          : VibrantBlend(
              kind: VibrancyKind.pill,
              dark: GlassGroupScope.brightnessOf(context) == Brightness.dark,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: GlassColors.black.withValues(alpha: opacity),
                ),
              ),
            ),
    );
  }

  Widget _row(
    Color? Function(int index) colorOf, {
    required bool semantics,
    bool vibrantTint = false,
    bool nativeGlyphs = false,
    Offset scale = const Offset(1, 1),
  }) {
    final labelShift = widget.onSearch == null
        ? 0.0
        : (_rtl ? -1 : 1) * TabBarMetrics.searchLabelShift;
    final l10n = cupertinoL10n(context);
    final tabs = widget.items.where((item) => !item.isSpacer).length;
    var place = 0;
    final row = Row(
      children: [
        SizedBox(width: _pillExtra / 2),
        for (var i = 0; i < _count; i++)
          if (widget.items[i].isSpacer)
            SizedBox(width: _itemWidth)
          else
            Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: i == widget.selectedIndex,
              label: widget.items[i].label,
              value: widget.items[i].badge,
              // "Tab 1 of 5", as CupertinoTabBar and UIKit say.
              hint: l10n.tabSemanticsLabel(tabIndex: ++place, tabCount: tabs),
              // As a tap: the selected tab picks nothing.
              onTap: () {
                if (i != widget.selectedIndex) widget.onSelected(i);
              },
              child: ExcludeSemantics(
                child: SizedBox(
                  width: _itemWidth,
                  height: _contentHeight,
                  child: _scaled(
                    scale,
                    _tab(
                      i,
                      colorOf(i),
                      vibrantTint: vibrantTint,
                      nativeGlyphs: nativeGlyphs,
                      labelShift: labelShift,
                    ),
                  ),
                ),
              ),
            ),
      ],
    );
    // The tabs grow with the bar (SwiftUI's `TabView`, iOS 26.4: held,
    // Home and Settings move out 4.4 pt as the bar grows 7 pt a side).
    // Always a transform (at rest the identity, which paints the row as it
    // is): adding one as the bar starts to grow rebuilt every tab from
    // nothing, twice a tap.
    final grown = Transform.scale(
      scaleX: _rowGrow.dx,
      scaleY: _rowGrow.dy,
      child: row,
    );
    return semantics ? grown : ExcludeSemantics(child: grown);
  }

  /// Tabs built on earlier frames, by what they were built from (see
  /// [_tab]); [_tabs] holds this frame's.
  Map<Object, Widget> _tabs = {};
  Map<Object, Widget> _lastTabs = {};

  /// Starts a frame's tabs: those not built again are dropped.
  void _startTabs() {
    _lastTabs = _tabs;
    _tabs = {};
  }

  /// Tab [i]'s glyphs and vibrancy, [tint] null for the tab bar's label
  /// colour. The same widget as on the last frame while nothing it is built
  /// from changed, so the frames of a tap rebuild no tab whose look stays
  /// (only the bar's growth, the lens and the pill move on most of them).
  /// What it reads from its own context, the glass's brightness and the
  /// label colour for the backdrop, rebuilds it when either changes (see
  /// [_TabLook]).
  Widget _tab(
    int i,
    Color? tint, {
    required bool vibrantTint,
    required bool nativeGlyphs,
    required double labelShift,
  }) {
    // The builder outlives this frame, and a kept item can move to another
    // position: it must read the item and not its index.
    final item = widget.items[i];
    final selected = i == widget.selectedIndex;
    final key = (
      item,
      tint,
      vibrantTint,
      nativeGlyphs,
      labelShift,
      selected,
      _nativeBar,
      _shaderBar,
      _ios27Lens,
      TabBarIos27.active,
      // The badge's red resolves against the bar's own context.
      item.badge == null
          ? null
          : CupertinoDynamicColor.resolve(GlassSystemColors.red, context),
    );
    final built = _tabs[key] ?? _lastTabs[key];
    if (built != null) return _tabs[key] = built;
    return _tabs[key] = _TabLook(
      builder: (dark, label) {
        final c = tint ?? label;
        // iOS's untinted labels are vibrant: over shader
        // glass they keep its hue and take their lightness.
        // The selected tint follows the glass too, less
        // (only in the plain row: lens copies are filtered).
        // Over native glass, which Flutter cannot see,
        // native glass draws them as its own content: the
        // tint following it as the shader does, the labels
        // vibrant. A badge keeps its colours.
        return GlassContentGlyphs(
          enabled: _nativeBar && nativeGlyphs && item.badge == null,
          color: c,
          vibrant: tint == null,
          gain: tint == null ? 1 : TabBarMetrics.tintVibrancyGain,
          reference: tint == null
              ? (dark
                    ? TabBarMetrics.nativeLabelVibrancyLevelDark
                    : TabBarMetrics.nativeLabelVibrancyLevel)
              : dark
              ? (TabBarIos27.active
                    ? TabBarIos27.tintReferenceDark
                    : TabBarMetrics.tintVibrancyReferenceDark)
              : TabBarMetrics.tintVibrancyReference,
          child: VibrantBlend(
            enabled: _shaderBar && (tint == null || vibrantTint),
            kind: tint == null ? VibrancyKind.label : VibrancyKind.tint,
            dark: dark,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // The glyph overhangs the bottom of its slot: iOS sets
                // the icon and label closer than a 28 pt box allows.
                SizedBox(
                  height: TabBarMetrics.iconSlot,
                  child: OverflowBox(
                    maxHeight: TabBarMetrics.iconSize + TabBarMetrics.iconDrop,
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: TabBarMetrics.iconDrop,
                      ),
                      child: _icon(
                        item,
                        // On iOS 27 it changes with the tint.
                        _ios27Lens ? tint != null : selected,
                        c,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: TabBarMetrics.labelGap),
                // UIKit sizes a label to whole points and sets
                // its text at the start, so the ink sits a little
                // towards the start of the tab. Beside the search
                // tab it sets them further towards the end.
                Transform.translate(
                  offset: Offset(labelShift, 0),
                  child: IntrinsicWidth(
                    stepWidth: 1,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: TabBarMetrics.label.copyWith(color: c),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The tabs' scale with the bar's growth, set by [_bar].
  Offset _rowGrow = const Offset(1, 1);

  /// Unselected tabs: iOS's tab bar label, dark over light content and
  /// light over dark (GlassForeground's sampled brightness).
  static Color _labelColor(BuildContext context) =>
      GlassForeground.backgroundBrightnessOf(context) == Brightness.light
      ? TabBarIos27.label.color
      : TabBarIos27.label.darkColor;

  /// iOS magnifies each tab under the lens about its own centre, so a tab
  /// at the lens's rim stays in view. Always a transform, as for the row's
  /// growth.
  Widget _scaled(Offset scale, Widget child) =>
      Transform.scale(scaleX: scale.dx, scaleY: scale.dy, child: child);

  /// The tab's icon, with its badge at the top trailing corner.
  Widget _icon(GlassTabBarItem item, bool isSelected, Color? color) {
    final icon = IconTheme.merge(
      data: IconThemeData(size: TabBarMetrics.iconSize, color: color),
      // A square of the icon's size, so a custom widget keeps the badge
      // and lens in place.
      child: SizedBox.square(
        dimension: TabBarMetrics.iconSize,
        child: Center(child: item.iconFor(selected: isSelected)),
      ),
    );
    final badge = item.badge;
    if (badge == null) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        // Top leading corner at badgeOffset from the icon's centre: a
        // longer count grows towards the end, as on iOS.
        PositionedDirectional(
          start: TabBarMetrics.iconSize / 2 + TabBarMetrics.badgeOffset.dx,
          top: TabBarMetrics.iconSize / 2 + TabBarMetrics.badgeOffset.dy,
          child: badge.isEmpty
              // iOS draws an empty badge as a plain circle.
              ? SizedBox.square(
                  dimension: TabBarMetrics.emptyBadge,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: const CircleBorder(),
                      color: CupertinoDynamicColor.resolve(
                        GlassSystemColors.red,
                        context,
                      ),
                    ),
                  ),
                )
              // Any glass mode draws the iOS badge; this bar is never
              // Material.
              : GlassBadge(label: badge, mode: GlassRenderMode.shader),
        ),
      ],
    );
  }
}

/// Builds a tab for the glass's brightness and the tab bar's label colour
/// where it sits, again only when either changes. Both come from scopes
/// that notify on every frame of a press (the group's constants follow the
/// bar's light), which rebuilt every tab on every frame.
class _TabLook extends StatefulWidget {
  const _TabLook({required this.builder});

  /// Builds the tab for whether the glass is [dark] and the [label] colour.
  final Widget Function(bool dark, Color label) builder;

  @override
  State<_TabLook> createState() => _TabLookState();
}

class _TabLookState extends State<_TabLook> {
  (bool, Color)? _look;
  Widget? _built;

  @override
  void didUpdateWidget(_TabLook old) {
    super.didUpdateWidget(old);
    if (!identical(old.builder, widget.builder)) _built = null;
  }

  @override
  Widget build(BuildContext context) {
    final look = (
      GlassGroupScope.brightnessOf(context) == Brightness.dark,
      _GlassTabBarState._labelColor(context),
    );
    final built = _built;
    if (built != null && look == _look) return built;
    _look = look;
    return _built = widget.builder(look.$1, look.$2);
  }
}
