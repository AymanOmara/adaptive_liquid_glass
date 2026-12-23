import 'package:flutter/rendering.dart';

import 'glass_entry.dart';
import 'glass_fill_style.dart';
import 'glass_registry.dart';
import 'registry_refresh.dart';

/// See [GlassContentFill].
class RenderGlassContentFill extends RenderProxyBox with RegistryRefresh {
  /// Creates the render object.
  RenderGlassContentFill({
    required this._entry,
    required GlassRegistry? registry,
    required this._style,
    required this._opacity,
  }) {
    this.registry = registry;
  }

  GlassEntry? _entry;

  /// The enclosing glass.
  GlassEntry? get entry => _entry;
  set entry(GlassEntry? value) {
    if (value == _entry) return;
    if (attached) _entry?.fills.remove(this);
    _entry = value;
    if (attached) _entry?.fills.add(this);
    refreshRegistry();
  }

  GlassFillStyle _style;

  /// See [GlassContentFill.style].
  GlassFillStyle get style => _style;
  set style(GlassFillStyle value) {
    if (value == _style) return;
    _style = value;
    refreshRegistry();
  }

  double _opacity;

  /// See [GlassContentFill.opacity].
  double get opacity => _opacity;
  set opacity(double value) {
    if (value == _opacity) return;
    _opacity = value;
    refreshRegistry();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _entry?.fills.add(this);
  }

  @override
  void detach() {
    _entry?.fills.remove(this);
    super.detach();
  }

  @override
  void performLayout() {
    final old = hasSize ? size : null;
    super.performLayout();
    if (old != size) refreshRegistry();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    refreshRegistryIfMoved();
  }
}
