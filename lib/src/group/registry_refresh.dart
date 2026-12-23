import 'package:flutter/foundation.dart' show protected;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'glass_registry.dart';

/// A box whose content the group's glass draws: repaints the group when the
/// content changes or moves. Internal.
mixin RegistryRefresh on RenderBox {
  /// The registry to refresh when this box changes.
  GlassRegistry? registry;

  Matrix4? _lastTransform;

  /// Repaints the group after this frame.
  @protected
  void refreshRegistry() {
    if (!attached) return;
    final r = registry;
    if (r == null) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) r.markNeedsPaint();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// Repaints the group if this box moved since its last paint (the pill
  /// slides with the selection). Call while painting.
  @protected
  void refreshRegistryIfMoved() {
    final t = getTransformTo(null);
    if (_lastTransform != t) refreshRegistry();
    _lastTransform = t;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    refreshRegistry();
  }

  @override
  void detach() {
    registry?.markNeedsPaint();
    super.detach();
  }
}
