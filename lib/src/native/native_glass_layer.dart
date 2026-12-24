import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass_variant.dart';
import '../group/entry_geometry.dart';
import '../group/glass_entry.dart';
import '../group/glass_group_scope.dart';
import '../group/glass_press_geometry.dart';
import '../group/glass_registry.dart';
import 'glass_batch.dart';
import 'shader_glass_keep_out.dart';

/// How far the native view extends past the group on each side.
const double kNativeOverhang = 24;

/// Live native glass views above which a debug build warns once.
const int kNativeGroupWarningThreshold = 8;

/// One shape for a native view: an entry's geometry and the opacity of
/// the ancestors between it and the view (null: none; drawn opaque).
typedef NativeGlassShape = ({EntryGeometry geometry, double? opacity});

/// [registry]'s drawable entries for a group whose render box is [box],
/// recording each entry's drawn rect in group-local coordinates
/// (`GlassEntry.lastDrawnLocal`, used for removal ghosts). Null while
/// [box] is not laid out or not invertible.
List<EntryGeometry>? nativeGroupGeometry(
  RenderBox? box,
  GlassRegistry registry,
) {
  if (box == null || !box.attached || !box.hasSize) return null;
  final toGlobal = box.getTransformTo(null);
  final fromGlobal = Matrix4.tryInvert(toGlobal);
  if (fromGlobal == null) return null;
  final out = collectEntryGeometry(registry, toGlobal);
  for (final g in out) {
    g.entry.lastDrawnLocal = MatrixUtils.transformRect(fromGlobal, g.drawn);
  }
  return out;
}

/// The light SwiftUI's pressed `.interactive()` glass takes on, in native
/// mode: white added over the whole shape plus a Gaussian under the finger,
/// and the glass's colours made more saturated.
///
/// Measured on iOS 26.4 (`tool/fidelity/record_motion.sh`, `MODE=native`,
/// `press-capsule-photo-*` and `press-clear-capsule-photo-*`: a 200x56
/// capsule over the photo, held 0.7 s off centre, light and dark) and
/// scored by `tool/native/score_press.py`: SwiftUI's frames minus this
/// package's native frames (same Apple glass, same growth; the rest frames
/// match exactly), inside the shape, over the held press and its release.
/// SwiftUI's press also scales the glass's chroma (1.11 light, 1.16 dark,
/// 1.05 clear, over the rest frame) from the touch until the light goes
/// out; white alone left it at 0.98 / 0.99 / 0.92. With the saturation and
/// the refitted lifts the in-shape error over a press fell from 2.39 to
/// 1.34 (regular light), 3.74 to 1.69 (regular dark), 4.71 to 2.12 (clear
/// light) and 4.83 to 2.26 (clear dark), out of 255
/// (`tool/reference/native_press.json`). The lifts are asked about 10%
/// above the fits: SwiftUI adds 89% (light) and 93% (dark) of a
/// `.plusLighter` white inside the glass (measured).
abstract final class NativePressLight {
  /// White added over a pressed light-mode shape.
  static const double lightLift = 0.048;

  /// Peak of the light-mode Gaussian under the finger.
  static const double lightGlow = 0.020;

  /// White added over a pressed dark-mode shape.
  static const double darkLift = 0.053;

  /// Peak of the dark-mode Gaussian under the finger.
  static const double darkGlow = 0.070;

  /// Clear glass's fitted light-mode uniform lift.
  static const double clearLightLift = 0.0495;

  /// Clear glass's fitted light-mode finger glow.
  static const double clearLightGlow = 0.047;

  /// Clear glass's fitted dark-mode uniform lift.
  static const double clearDarkLift = 0.050;

  /// Clear glass's fitted dark-mode finger glow.
  static const double clearDarkGlow = 0.047;

  /// The Gaussian's σ, points (fits: 39 light, 43 dark; the shader path's
  /// measured glow is 42).
  static const double sigma = 41;

  /// Saturation of a pressed light-mode regular shape. SwiftUI's press
  /// scales the glass's chroma from the touch until the light goes out
  /// (chroma gain over the rest frame: SwiftUI 1.11, native white alone
  /// 0.98). Asked above the gain: the white lift dilutes it again.
  static const double lightSaturation = 1.15;

  /// Saturation of a pressed dark-mode regular shape (SwiftUI 1.16,
  /// native 0.99).
  static const double darkSaturation = 1.17;

  /// Saturation of a pressed clear shape, light and dark (SwiftUI 1.05,
  /// native 0.92: the grown clear lens alone dilutes the colours).
  static const double clearSaturation = 1.17;

  /// Long side (pt) below which a pressed shape frosts: SwiftUI mixes
  /// circles 44–104 pt, a 72×44 capsule and a 72 pt rounded square about
  /// 36% toward a light grey, pixel for pixel (residual 15 → 0.4 of 255 on
  /// the 44 pt circle), but not a 120 pt circle or a 120×44 capsule
  /// (`press-frost-*`). The same bound as
  /// [GlassMotionConstants.pressSmallLength].
  static const double frostLength = 112;

  /// Share of a pressed small light-mode regular shape mixed toward
  /// [lightFrostWhite].
  static const double lightFrost = 0.355;

  /// Grey a pressed small light-mode regular shape is mixed toward.
  static const double lightFrostWhite = 0.984;

  /// Share of a pressed small dark-mode shape mixed toward [darkFrostWhite].
  static const double darkFrost = 0.375;

  /// Grey a pressed small dark-mode shape is mixed toward.
  static const double darkFrostWhite = 0.887;

  /// Share of a pressed small light-mode clear shape mixed toward
  /// [clearFrostWhite]. Clear dark is unmeasured and takes the dark values.
  static const double clearFrost = 0.373;

  /// Grey a pressed small light-mode clear shape is mixed toward.
  static const double clearFrostWhite = 0.932;

  /// Share of a small shape's release hold over which its finger glow fades
  /// out, start and end: late in the hold SwiftUI keeps only the uniform
  /// lift (~13/255 on 44 pt circles, light, dark and clear alike), while the
  /// glow held there left native 9 to 18/255 brighter (`press-frost-*`).
  static const double holdGlowFadeStart = 0.3;

  /// End of the fade; see [holdGlowFadeStart].
  static const double holdGlowFadeEnd = 0.8;

  /// Dark mode's start of the fade: SwiftUI's dark 44 pt circle dims
  /// sooner after the release.
  static const double darkHoldGlowFadeStart = 0.15;

  /// Dark mode's end of the fade.
  static const double darkHoldGlowFadeEnd = 0.6;

  /// Long side (pt) up to which the glow fades fully and the lift holds
  /// unfaded to the end of the hold (SwiftUI's ~13/255; the large shapes'
  /// fading lift left 44 pt circles 2 to 3/255 short); both taper up to
  /// [holdGlowFadeLength], where SwiftUI's late hold keeps the glow (an
  /// 88 pt circle matched without the fade and fell 2/255 short with it).
  static const double holdGlowFullLength = 72;

  /// Long side (pt) from which the glow no longer fades.
  static const double holdGlowFadeLength = 96;
}

/// Hosts SwiftUI's own Liquid Glass (a `GlassEffectContainer` with one
/// `.glassEffect` view per member) behind the group's content and keeps its
/// shapes, appearance and unions in sync.
///
/// When [batchable] (the group a `LiquidGlass` made for itself) and a
/// [GlassBatch] above can take it, the batch's view draws the glass and
/// this layer creates no view of its own.
class NativeGlassLayer extends StatefulWidget {
  /// Creates the layer.
  const NativeGlassLayer({
    super.key,
    required this.registry,
    required this.spacing,
    this.batchable = false,
    this.ready = true,
    required this.child,
  });

  /// Members.
  final GlassRegistry registry;

  /// Container spacing.
  final double spacing;

  /// Whether an enclosing [GlassBatch] may draw this group's glass.
  final bool batchable;

  /// Whether the glass may be drawn yet: false while the group still has to
  /// find out if a native view here would grey shader glass.
  final bool ready;

  /// Group content.
  final Widget child;

  /// Native glass views alive now (debug builds only; 0 in release).
  @visibleForTesting
  static int get debugLiveCount => _NativeGlassViewState._live;

  /// Whether the too-many-views warning was printed; reset it in tests.
  @visibleForTesting
  static bool debugWarned = false;

  @override
  State<NativeGlassLayer> createState() => _NativeGlassLayerState();
}

class _NativeGlassLayerState extends State<NativeGlassLayer>
    implements NativeGlassBatchClient {
  /// The batch drawing this group's glass, or null when the group has a
  /// view of its own.
  NativeGlassBatch? _batch;

  /// Set when a batch gave this group back (it could not draw it
  /// faithfully); the group then keeps a view of its own for good.
  bool _ejected = false;

  @override
  GlassRegistry get registry => widget.registry;

  @override
  RenderBox? get groupBox =>
      mounted ? context.findRenderObject() as RenderBox? : null;

  @override
  void eject() {
    _batch = null;
    if (!_ejected && mounted) setState(() => _ejected = true);
  }

  @override
  void release() {
    if (_batch == null) return;
    _batch = null;
    if (mounted) setState(() {});
  }

  void _syncBatch() {
    final next = widget.ready && widget.batchable && !_ejected
        ? GlassBatchScope.joinable(context)
        : null;
    if (identical(next, _batch)) return;
    _batch?.remove(this);
    _batch = next;
    next?.add(this);
  }

  @override
  void didUpdateWidget(NativeGlassLayer old) {
    super.didUpdateWidget(old);
    if (old.registry != widget.registry) {
      // Re-join (in build) so the batch listens to the new registry.
      _batch?.remove(this);
      _batch = null;
    }
  }

  @override
  void deactivate() {
    _batch?.remove(this);
    _batch = null;
    super.deactivate();
  }

  @override
  void dispose() {
    _batch?.remove(this);
    _batch = null;
    super.dispose();
  }

  List<NativeGlassShape>? _shapes() => nativeGroupGeometry(
    context.findRenderObject() as RenderBox?,
    widget.registry,
  )?.map<NativeGlassShape>((g) => (geometry: g, opacity: null)).toList();

  @override
  Widget build(BuildContext context) {
    _syncBatch();
    // Physical left/top/right/bottom on purpose: this is geometry, not
    // reading order, so it is correct in RTL too.
    // Passthrough: the group's child sees the group's own constraints, as
    // in the shader and material paths. The slot stays while batched, so
    // joining or leaving a batch never remounts the content.
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        NativeOverhangSlot(
          child: _batch != null || !widget.ready
              ? const SizedBox.shrink()
              : NativeGlassView(
                  spacing: widget.spacing,
                  repaint: widget.registry,
                  shapes: _shapes,
                ),
        ),
        widget.child,
      ],
    );
  }
}

/// The platform view: one SwiftUI `GlassEffectContainer` drawing [shapes],
/// sized by its parent (a group or a batch plus [kNativeOverhang] on each
/// side).
class NativeGlassView extends StatefulWidget {
  /// Creates the view.
  const NativeGlassView({
    super.key,
    required this.spacing,
    required this.repaint,
    required this.shapes,
  });

  /// Container spacing.
  final double spacing;

  /// Notifies when [shapes] may have changed.
  final Listenable repaint;

  /// The shapes to draw (geometry in global coordinates); null skips the
  /// push.
  final List<NativeGlassShape>? Function() shapes;

  @override
  State<NativeGlassView> createState() => _NativeGlassViewState();
}

class _NativeGlassViewState extends State<NativeGlassView> {
  MethodChannel? _channel;
  bool _scheduled = false;

  /// The last payload sent, to skip identical pushes.
  Map<String, Object?>? _lastSent;

  /// Whether the glass renders in dark appearance (the platform brightness
  /// in scope, as the shader path uses).
  bool _dark = false;

  /// A stable id per entry (SwiftUI's `ForEach` identity), so a member keeps
  /// its id when others are added or removed.
  final Expando<int> _ids = Expando<int>('native glass id');
  int _nextId = 0;

  /// Glyph mask keys the platform view already has (see [_glyphs]).
  final Set<int> _sentMasks = <int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The group's resolved brightness. Without any (no MediaQuery above the
    // group) this draws light, deliberately: the appearance flag must always
    // go out, and light was this layer's behaviour without a brightness to
    // read. See GlassGroupScope.maybeBrightnessOf.
    final dark = GlassGroupScope.maybeBrightnessOf(context) == Brightness.dark;
    if (dark != _dark) {
      _dark = dark;
      _schedule();
    }
  }

  /// Native views alive now, counted in debug builds only.
  static int _live = 0;

  @override
  void initState() {
    super.initState();
    widget.repaint.addListener(_schedule);
    assert(() {
      _live++;
      if (_live > kNativeGroupWarningThreshold &&
          !NativeGlassLayer.debugWarned) {
        NativeGlassLayer.debugWarned = true;
        debugPrint(
          'adaptive_liquid_glass: $_live GlassGroups are on screen, each '
          'hosting its own native glass view, and every view is costly to '
          'create on iOS. A LiquidGlass outside a GlassGroup gets a group of '
          'its own: wrap repeated glass (list rows, chip rows, sheet content) '
          'in one shared GlassGroup or GlassBatch.',
        );
      }
      return true;
    }());
  }

  @override
  void didUpdateWidget(NativeGlassView old) {
    super.didUpdateWidget(old);
    if (old.repaint != widget.repaint) {
      old.repaint.removeListener(_schedule);
      widget.repaint.addListener(_schedule);
    }
    _schedule();
  }

  @override
  void dispose() {
    widget.repaint.removeListener(_schedule);
    assert(() {
      _live--;
      return true;
    }());
    super.dispose();
  }

  /// Coalesces changes into one push after the frame's layout.
  ///
  /// A change reported during post-frame callbacks (a member that moved
  /// without the group repainting) comes after layout and paint already, so
  /// it is pushed now instead of a frame later.
  void _schedule() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.postFrameCallbacks) {
      if (mounted) _push();
      return;
    }
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _push();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _push() {
    // Collected even before the platform view exists: that records where
    // each entry was drawn (see nativeGroupGeometry).
    final collected = widget.shapes();
    if (collected == null) return;
    final view = context.findRenderObject() as RenderBox?;
    if (view == null || !view.attached || !view.hasSize) return;
    final fromGlobal = Matrix4.tryInvert(view.getTransformTo(null));
    if (fromGlobal == null) return;
    final shapes = <Map<String, Object?>>[];
    // unionId objects become small indices (SwiftUI's glassEffectUnion id).
    final unions = <Object, int>{};
    // Masks the platform view does not have yet, sent once each.
    final masks = <Object?>[];
    final used = <int>{};
    for (final (:geometry, :opacity) in collected) {
      final r = MatrixUtils.transformRect(fromGlobal, geometry.drawn);
      final entry = geometry.entry;
      final glass = entry.glass;
      shapes.add({
        'id': _ids[entry] ??= _nextId++,
        'x': r.left,
        'y': r.top,
        'w': r.width,
        'h': r.height,
        'radius': geometry.radius,
        'capsule': geometry.circularCorners,
        'variant': glass.variant == GlassVariant.clear ? 1 : 0,
        'tint': glass.tintColor?.toARGB32(),
        'interactive': glass.isInteractive,
        'union': switch (entry.unionId) {
          null => null,
          final id => unions.putIfAbsent(id, () => unions.length),
        },
        'fills': _fills(entry, geometry.drawn),
        'glyphs': _glyphs(entry, geometry.drawn, masks, used),
        'glow': ?_glow(entry, geometry.drawn),
        'opacity': ?opacity,
      });
    }
    final channel = _channel;
    if (channel == null) return;
    final payload = <String, Object?>{
      'spacing': widget.spacing,
      'dark': _dark,
      'shapes': shapes,
    };
    final last = _lastSent;
    if (masks.isEmpty && last != null && _samePayload(last, payload)) return;
    _lastSent = payload;
    _sentMasks.retainAll(used);
    channel.invokeMethod<void>('setShapes', {...payload, 'masks': masks});
  }

  /// [entry]'s press light as x, y (points, relative to the drawn glass
  /// [drawn], global), the Gaussian's peak and σ, the lift over the whole
  /// shape, the saturation, and the frost and its grey; null when not
  /// pressed.
  ///
  /// SwiftUI's `.interactive()` glass lights up only under its own touches,
  /// which Flutter keeps, so the press's light is drawn here, scaled by
  /// [GlassPressGeometry.light]; see [NativePressLight].
  List<double>? _glow(GlassEntry entry, Rect drawn) {
    final press = entry.press;
    final touch = press.touch;
    final box = entry.box;
    if (touch == null || press.light <= 0 || box == null || !box.attached) {
      return null;
    }
    final p = MatrixUtils.transformPoint(box.getTransformTo(null), touch);
    final clear = entry.glass.variant == GlassVariant.clear;
    final small = box.size.longestSide < NativePressLight.frostLength;
    final (frost, frostWhite) = !small
        ? (0.0, 1.0)
        : _dark
        ? (NativePressLight.darkFrost, NativePressLight.darkFrostWhite)
        : clear
        ? (NativePressLight.clearFrost, NativePressLight.clearFrostWhite)
        : (NativePressLight.lightFrost, NativePressLight.lightFrostWhite);
    final peak = clear
        ? (_dark
              ? NativePressLight.clearDarkGlow
              : NativePressLight.clearLightGlow)
        : (_dark ? NativePressLight.darkGlow : NativePressLight.lightGlow);
    final lift = clear
        ? (_dark
              ? NativePressLight.clearDarkLift
              : NativePressLight.clearLightLift)
        : (_dark ? NativePressLight.darkLift : NativePressLight.lightLift);
    final fadeShare =
        1 -
        _smoothstep(
          NativePressLight.holdGlowFullLength,
          NativePressLight.holdGlowFadeLength,
          box.size.longestSide,
        );
    final glowLeft =
        1 -
        fadeShare *
            _smoothstep(
              _dark
                  ? NativePressLight.darkHoldGlowFadeStart
                  : NativePressLight.holdGlowFadeStart,
              _dark
                  ? NativePressLight.darkHoldGlowFadeEnd
                  : NativePressLight.holdGlowFadeEnd,
              press.released,
            );
    final liftLight = press.light + fadeShare * (1 - press.light);
    return [
      p.dx - drawn.left,
      p.dy - drawn.top,
      peak * press.light * glowLeft,
      NativePressLight.sigma,
      lift * liftLight,
      clear
          ? NativePressLight.clearSaturation
          : (_dark
                ? NativePressLight.darkSaturation
                : NativePressLight.lightSaturation),
      // The frost has its own envelope: on within a frame or two, eased
      // off ~14 frames after the release, without the spring's rebound.
      frost * press.frost,
      frostWhite,
    ];
  }

  static double _smoothstep(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// [entry]'s content fills, flattened as x, y, w, h (points, relative to
  /// the drawn glass [drawn], global), opacity and style per fill.
  static List<double> _fills(GlassEntry entry, Rect drawn) => [
    for (final f in entry.fills)
      if (f.attached && f.hasSize)
        ...() {
          final r = MatrixUtils.transformRect(
            f.getTransformTo(null),
            Offset.zero & f.size,
          );
          return [
            r.left - drawn.left,
            r.top - drawn.top,
            r.width,
            r.height,
            f.opacity,
            f.style.index.toDouble(),
          ];
        }(),
  ];

  /// [entry]'s glyph masks, flattened as x, y, w, h (points, relative to
  /// the drawn glass [drawn], global), the mask's key, colour (ARGB), gain,
  /// reference and vibrancy (1 or 0) per mask. Masks the platform view
  /// lacks are added to [masks] as key, width, height and bytes; every key
  /// drawn goes in [used].
  List<double> _glyphs(
    GlassEntry entry,
    Rect drawn,
    List<Object?> masks,
    Set<int> used,
  ) => [
    for (final g in entry.glyphs)
      if (g.attached && g.drawsNatively)
        ...() {
          final key = g.maskKey;
          used.add(key);
          if (_sentMasks.add(key)) {
            masks.addAll([key, g.maskWidth, g.maskHeight, g.mask]);
          }
          final r = MatrixUtils.transformRect(
            g.getTransformTo(null),
            g.maskRect,
          );
          return [
            r.left - drawn.left,
            r.top - drawn.top,
            r.width,
            r.height,
            key.toDouble(),
            g.color.toARGB32().toDouble(),
            g.gain,
            g.reference,
            g.vibrant ? 1.0 : 0.0,
          ];
        }(),
  ];

  static bool _samePayload(Map<String, Object?> a, Map<String, Object?> b) {
    if (a['spacing'] != b['spacing'] || a['dark'] != b['dark']) return false;
    final sa = a['shapes']! as List<Map<String, Object?>>;
    final sb = b['shapes']! as List<Map<String, Object?>>;
    if (sa.length != sb.length) return false;
    for (var i = 0; i < sa.length; i++) {
      final x = sa[i];
      final y = sb[i];
      if (x.length != y.length) return false;
      for (final k in x.keys) {
        final a = x[k];
        final b = y[k];
        if (a is List<double> && b is List<double>) {
          if (!listEquals(a, b)) return false;
        } else if (a != b) {
          return false;
        }
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Glass is visual only: UIKit interaction is off, and the view must
    // never take part in Flutter hit testing or the gesture arena.
    return IgnorePointer(
      child: UiKitView(
        viewType: 'adaptive_liquid_glass/native_glass',
        creationParams: <String, Object?>{
          'spacing': widget.spacing,
          'dark': _dark,
          'shapes': const <Object?>[],
        },
        creationParamsCodec: const StandardMessageCodec(),
        hitTestBehavior: PlatformViewHitTestBehavior.transparent,
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('adaptive_liquid_glass/native_glass_$id');
          _lastSent = null;
          _sentMasks.clear();
          _push();
        },
      ),
    );
  }
}
