import 'package:flutter/widgets.dart';

/// Put above the app by `GlassMaterialBridge`, for apps still on
/// `package:flutter/material.dart`: how to give that library's widgets
/// (a `ListTile`, a `TextField`) the `Material` ancestor they need on the
/// package's own surfaces.
///
/// The package's sheets, alerts and popovers carry a `material_ui`
/// `Material`, which the old library's widgets do not see. With no scope
/// (an app on `material_ui`) nothing is added.
class GlassLegacySurfaceScope extends InheritedWidget {
  /// Wraps the app's content on the package's surfaces with [wrap].
  const GlassLegacySurfaceScope({
    super.key,
    required this.wrap,
    required super.child,
  });

  /// Gives its child a transparent `Material` of the app's library.
  final Widget Function(Widget child) wrap;

  @override
  bool updateShouldNotify(GlassLegacySurfaceScope oldWidget) =>
      wrap != oldWidget.wrap;
}

/// [child] on a transparent Material of the app's own library when the
/// app is on `package:flutter/material.dart` (see
/// [GlassLegacySurfaceScope]); otherwise [child] as it is.
Widget glassLegacySurface(Widget child) => Builder(
  builder: (context) {
    final scope = context
        .getInheritedWidgetOfExactType<GlassLegacySurfaceScope>();
    return scope == null ? child : scope.wrap(child);
  },
);
