import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../group/glass_group_scope.dart';
import '../group/glass_registry.dart';
import '../layer/glass_layer.dart';
import 'native_glass_layer.dart';
import 'shader_glass_keep_out.dart';

/// Draws the native glass of the ungrouped `LiquidGlass` widgets below it
/// in one platform view, on iOS 26+.
///
/// A `LiquidGlass` outside any `GlassGroup` gets a group of its own, and on
/// iOS 26 every group hosts a native (SwiftUI) platform view, which is slow
/// to create: a sheet of 29 chips made 29 views and stalled for about a
/// second. Put a batch around such content and those groups draw through
/// the batch's single view instead. Unlike a `GlassGroup`, a batch never
/// merges anything: each glass keeps its own group (morphs, unions,
/// brightness), the shapes only share a view, with spacing 0.
///
/// ```dart
/// SingleChildScrollView(
///   child: GlassBatch(
///     child: Wrap(
///       spacing: 8,
///       runSpacing: 8,
///       children: [for (final tag in tags) GlassChip(label: tag)],
///     ),
///   ),
/// )
/// ```
///
/// The batch's view sits behind the batch's whole child, so batched glass
/// is drawn beneath everything in it. Glass therefore joins only where that
/// looks the same as its own view would, and otherwise keeps a view of its
/// own (correct, just not batched):
///
/// * **Scrolling**: glass inside a scroll view joins only a batch inside
///   that same scroll view (around the scrolled content, as above), so the
///   view scrolls with it and the viewport clips it.
/// * **Content beneath**: glass over something else in the batch (a
///   coloured, decorated or custom-painted ancestor, a card or `Material`,
///   a backdrop filter, or an earlier sibling it overlaps, glass included)
///   keeps its own view, since the batch's view would draw under that.
/// * **Clips and transforms**: glass partly cut by a clip between it and
///   the batch, or rotated or skewed relative to it, keeps its own view.
///   Glass clipped away entirely, or not painted (`Offstage`, zero
///   opacity), is left out; other opacity between it and the batch is
///   applied to its glass.
/// * **Shader glass**: while shader glass overlaps the batch (a shader tab
///   bar over it, or a shader chip inside), all of its glass leaves: the
///   view spans the whole batch and iOS would draw that shader glass grey.
/// * **Overlays and other paths**: glass shown through an `OverlayPortal`
///   (menus, popovers) or a `CompositedTransformFollower`, in a different
///   brightness, or drawn by the shader or Material paths, is unaffected.
///
/// Glass that leaves a batch for these reasons keeps its own view from
/// then on (after shader glass it comes back). Glass inside an explicit `GlassGroup` is that group's, never a
/// batch's. With `LiquidGlassThemeData.batchImplicitGroups`, sheets and
/// `GlassScaffold` bodies place a batch themselves. Without native glass
/// (Android, older iOS, shader mode) a batch only lays out its child.
class GlassBatch extends StatefulWidget {
  /// Batches the native glass of [child].
  const GlassBatch({super.key, required this.child});

  /// Content containing ungrouped `LiquidGlass` widgets.
  final Widget child;

  @override
  State<GlassBatch> createState() => _GlassBatchState();
}

class _GlassBatchState extends State<GlassBatch> {
  late final NativeGlassBatch _batch = NativeGlassBatch(
    hostBox: () => mounted ? context.findRenderObject() as RenderBox? : null,
    onClientsChanged: _onClients,
  );

  /// Whether the view exists: only while some group draws through it.
  bool _hasClients = false;

  @override
  void initState() {
    super.initState();
    ShaderGlassKeepOut.instance.addListener(_onKeepOut);
  }

  /// Gives every group back while shader glass overlaps the batch: the one
  /// view spans all of it, so it would grey that glass wherever it is.
  void _onKeepOut() {
    if (!mounted) return;
    final covers = nativeGlassWouldCover(
      context.findRenderObject() as RenderBox?,
      context: context,
      descendants: true,
    );
    if (covers != _batch.closed) setState(() => _batch.closed = covers);
  }

  void _onClients() {
    // Groups join while building, leave while unmounting and are given
    // back while painting, so this always runs inside some build or frame
    // phase. A build can also happen outside a frame (runApp builds the
    // first tree with the scheduler idle), so the phase alone can't tell:
    // always defer the rebuild to after the current frame.
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _onKeepOut();
        if (!mounted || _hasClients == _batch.hasClients) return;
        setState(() => _hasClients = _batch.hasClients);
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    ShaderGlassKeepOut.instance.removeListener(_onKeepOut);
    _batch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassBatchScope(
    batch: _batch,
    open: !_batch.closed,
    scrollable: Scrollable.maybeOf(context),
    brightness: GlassGroupScope.maybeBrightnessOf(context),
    // Passthrough and a fixed slot, as NativeGlassLayer: the child keeps
    // its constraints and is never remounted when the view comes or goes.
    child: Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        NativeOverhangSlot(
          child: _hasClients
              ? NativeGlassView(
                  spacing: 0,
                  repaint: _batch,
                  shapes: _batch.shapes,
                )
              : const SizedBox.shrink(),
        ),
        widget.child,
      ],
    ),
  );
}

/// A group's native layer as a batch sees it.
abstract interface class NativeGlassBatchClient {
  /// The group's members.
  GlassRegistry get registry;

  /// The group's render box (morph rects are local to it).
  RenderBox? get groupBox;

  /// Called when the batch cannot draw the group: it must draw its own view
  /// from now on.
  void eject();

  /// Called when the batch closes: the group draws its own view until the
  /// batch opens again.
  void release();
}

/// Shares a [GlassBatch] with the implicit groups below it.
class GlassBatchScope extends InheritedWidget {
  /// Creates the scope.
  const GlassBatchScope({
    super.key,
    required this.batch,
    this.open = true,
    required this.scrollable,
    required this.brightness,
    required super.child,
  });

  /// The batch.
  final NativeGlassBatch batch;

  /// Whether the batch takes groups now (see [NativeGlassBatch.closed]).
  final bool open;

  /// The scroll view the batch is in; only glass in the same one joins.
  final ScrollableState? scrollable;

  /// The brightness the batch's view draws with.
  final Brightness? brightness;

  /// The batch an implicit group's native layer at [context] may draw
  /// through, or null: none above, or one the build-time rules rule out
  /// (see [GlassBatch]). Render-tree rules are checked by the batch when
  /// it draws.
  static NativeGlassBatch? joinable(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<GlassBatchScope>();
    if (scope == null || !scope.open) return null;
    if (!identical(Scrollable.maybeOf(context), scope.scrollable)) return null;
    if (GlassLayerOptOut.of(context)) return null;
    if (GlassGroupScope.maybeBrightnessOf(context) != scope.brightness) {
      return null;
    }
    var paints = false;
    context.visitAncestorElements((e) {
      final w = e.widget;
      if (identical(w, scope)) return false;
      paints = _widgetPaintsBeneath(w);
      return !paints;
    });
    return paints ? null : scope.batch;
  }

  /// Whether [w] paints something beneath its child (the batch's view
  /// would be drawn under it).
  static bool _widgetPaintsBeneath(Widget w) => switch (w) {
    ColoredBox(:final color) => color.a > 0,
    DecoratedBox(:final decoration, :final position) =>
      position == DecorationPosition.background && !_isBlank(decoration),
    PhysicalModel(:final color) => color.a > 0,
    PhysicalShape(:final color) => color.a > 0,
    CustomPaint(:final painter) => painter != null,
    BackdropFilter() => true,
    _ => false,
  };

  @override
  bool updateShouldNotify(GlassBatchScope old) =>
      old.batch != batch ||
      old.open != open ||
      old.scrollable != scrollable ||
      old.brightness != brightness;
}

/// Whether [d] paints nothing.
bool _isBlank(Decoration d) =>
    d is BoxDecoration &&
    (d.color == null || d.color!.a == 0) &&
    d.gradient == null &&
    d.image == null &&
    d.border == null &&
    (d.boxShadow == null || d.boxShadow!.isEmpty);

/// What lies between a batched group and the batch.
typedef _Path = ({bool hidden, double opacity, Rect? clip});

/// The groups drawing through one [GlassBatch] view; notifies when any of
/// them changes.
class NativeGlassBatch extends ChangeNotifier {
  /// Creates a batch.
  NativeGlassBatch({required this.hostBox, required this.onClientsChanged});

  /// The batch's render box (its view is its first child).
  final RenderBox? Function() hostBox;

  /// Called when the batch gains its first group or loses its last.
  final VoidCallback onClientsChanged;

  final List<NativeGlassBatchClient> _clients = [];
  final Map<NativeGlassBatchClient, GlassRegistry> _registries = {};

  /// Opacity animations between groups and the batch, listened to.
  Set<Listenable> _animations = {};
  bool _disposed = false;
  bool _closed = false;

  /// While closed the batch holds no groups: each draws its own view, or
  /// shader glass where that would cover some.
  bool get closed => _closed;
  set closed(bool value) {
    if (_disposed || _closed == value) return;
    _closed = value;
    if (!value) return;
    final clients = [..._clients];
    for (final c in clients) {
      _detach(c);
      c.release();
    }
    if (clients.isNotEmpty) onClientsChanged();
  }

  /// Whether any group draws through the batch.
  bool get hasClients => _clients.isNotEmpty;

  /// The groups drawing through the batch.
  @visibleForTesting
  List<NativeGlassBatchClient> get clients => List.unmodifiable(_clients);

  /// Adds [c].
  void add(NativeGlassBatchClient c) {
    if (_disposed || _closed || _clients.contains(c)) return;
    _clients.add(c);
    final r = c.registry;
    _registries[c] = r;
    r.addListener(_changed);
    if (_clients.length == 1) onClientsChanged();
    notifyListeners();
  }

  /// Removes [c].
  void remove(NativeGlassBatchClient c) {
    if (_disposed || !_detach(c)) return;
    if (_clients.isEmpty) onClientsChanged();
    notifyListeners();
  }

  bool _detach(NativeGlassBatchClient c) {
    if (!_clients.remove(c)) return false;
    _registries.remove(c)?.removeListener(_changed);
    return true;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// The batched shapes, in global coordinates. Groups the batch cannot
  /// draw faithfully are given back (see [GlassBatch]).
  List<NativeGlassShape>? shapes() {
    final host = hostBox();
    if (host == null || !host.attached || !host.hasSize) return null;
    final out = <NativeGlassShape>[];
    final animations = <Listenable>{};
    final ejected = <NativeGlassBatchClient>[];
    for (final c in _clients) {
      final box = c.groupBox;
      final geometry = nativeGroupGeometry(box, c.registry);
      if (box == null || geometry == null) continue;
      final path = _inspect(box, host, animations);
      if (path == null) {
        ejected.add(c);
        continue;
      }
      if (path.hidden) continue;
      final kept = <NativeGlassShape>[];
      var partlyClipped = false;
      for (final g in geometry) {
        final clip = path.clip;
        if (clip != null) {
          final visible = g.base.intersect(clip);
          if (visible.width <= 0 || visible.height <= 0) continue;
          if (!clip.inflate(0.5).contains(g.base.topLeft) ||
              !clip.inflate(0.5).contains(g.base.bottomRight)) {
            partlyClipped = true;
            break;
          }
        }
        kept.add((
          geometry: g,
          opacity: path.opacity == 1 ? null : path.opacity,
        ));
      }
      if (partlyClipped) {
        ejected.add(c);
        continue;
      }
      out.addAll(kept);
    }
    _listenTo(animations);
    for (final c in ejected) {
      _detach(c);
      c.eject();
    }
    if (ejected.isNotEmpty && _clients.isEmpty) onClientsChanged();
    return out;
  }

  void _listenTo(Set<Listenable> next) {
    for (final a in _animations.difference(next)) {
      a.removeListener(_changed);
    }
    for (final a in next.difference(_animations)) {
      a.addListener(_changed);
    }
    _animations = next;
  }

  /// The path from [box] up to [host], or null when the batch cannot draw
  /// [box]'s glass as its own view would (see [GlassBatch]).
  ///
  /// Walks up one parent at a time, keeping the box's rect and the clip in
  /// the current ancestor's coordinates, so each step costs one paint
  /// transform per child visited (this runs on every push, e.g. per scroll
  /// frame). The clip is returned in global coordinates.
  static _Path? _inspect(
    RenderBox box,
    RenderBox host,
    Set<Listenable> animations,
  ) {
    var rect = Offset.zero & box.size;
    Rect? clip;
    var hidden = false;
    var opacity = 1.0;
    RenderObject child = box;
    var parent = box.parent;
    while (parent != null) {
      final step = Matrix4.identity();
      parent.applyPaintTransform(child, step);
      if (!_axisAligned(step)) return null;
      rect = MatrixUtils.transformRect(step, rect);
      if (clip != null) clip = MatrixUtils.transformRect(step, clip);
      if (identical(parent, host)) break;
      if (_paintsBeneath(parent)) return null;
      if (!parent.paintsChild(child)) hidden = true;
      if (parent is RenderOpacity) {
        opacity *= parent.opacity;
      } else if (parent is RenderAnimatedOpacity) {
        opacity *= parent.opacity.value;
        animations.add(parent.opacity);
      }
      final c = parent.describeApproximatePaintClip(child);
      if (c != null) clip = clip == null ? c : clip.intersect(c);
      if (_earlierSiblingOverlaps(parent, child, rect)) return null;
      child = parent;
      parent = parent.parent;
    }
    // Not below the batch in the render tree (an OverlayPortal child).
    if (parent == null) return null;
    if (clip != null) {
      clip = MatrixUtils.transformRect(host.getTransformTo(null), clip);
    }
    return (hidden: hidden, opacity: opacity, clip: clip);
  }

  /// Whether [m] keeps rects axis-aligned (translation and scale only):
  /// the batch draws a rotated or skewed glass's bounding box, not it.
  static bool _axisAligned(Matrix4 m) {
    const e = 1e-6;
    return m.entry(0, 1).abs() <= e &&
        m.entry(1, 0).abs() <= e &&
        m.entry(3, 0).abs() <= e &&
        m.entry(3, 1).abs() <= e;
  }

  /// Whether [o] paints something beneath its children.
  static bool _paintsBeneath(RenderObject o) => switch (o) {
    RenderDecoratedBox(:final decoration, :final position) =>
      position == DecorationPosition.background && !_isBlank(decoration),
    RenderPhysicalModel(:final color) => color.a > 0,
    RenderPhysicalShape(:final color) => color.a > 0,
    RenderCustomPaint(:final painter) => painter != null,
    RenderBackdropFilter() => true,
    _ => false,
  };

  /// Whether a child of [parent] painted before [child] overlaps [rect]
  /// ([parent]'s coordinates): the batch's view would draw beneath it.
  static bool _earlierSiblingOverlaps(
    RenderObject parent,
    RenderObject child,
    Rect rect,
  ) {
    var before = true;
    var hit = false;
    parent.visitChildren((s) {
      if (!before || hit) return;
      if (identical(s, child)) {
        before = false;
        return;
      }
      if (s is! RenderBox || !s.attached || !s.hasSize || s.size.isEmpty) {
        return;
      }
      if (!parent.paintsChild(s)) return;
      final m = Matrix4.identity();
      parent.applyPaintTransform(s, m);
      final r = MatrixUtils.transformRect(m, s.paintBounds);
      final i = r.intersect(rect);
      if (i.width > 0.5 && i.height > 0.5) hit = true;
    });
    return hit;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final a in _animations) {
      a.removeListener(_changed);
    }
    _animations = {};
    for (final e in _registries.entries) {
      e.value.removeListener(_changed);
    }
    _registries.clear();
    _clients.clear();
    super.dispose();
  }
}
