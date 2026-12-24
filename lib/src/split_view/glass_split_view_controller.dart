import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';

import 'glass_split_view_column.dart';

/// The state of a [GlassSplitView]: which columns a wide layout shows and
/// which column a compact one is on (SwiftUI's `columnVisibility` and
/// `preferredCompactColumn` bindings).
///
/// Pass one to `GlassSplitView.controller` to drive it; without one the
/// view makes its own, reachable from its columns through
/// `GlassSplitView.of(context)`.
class GlassSplitViewController extends ChangeNotifier {
  /// Creates a controller.
  GlassSplitViewController({
    this._visibility = GlassSplitViewVisibility.automatic,
    this._compactColumn = GlassSplitViewColumn.sidebar,
  });

  GlassSplitViewVisibility _visibility;
  GlassSplitViewColumn _compactColumn;
  bool _automaticShowsSidebar = true;

  /// Whether [GlassSplitViewVisibility.automatic] shows the sidebar: the
  /// view sets it, by its room.
  @internal
  bool get automaticShowsSidebar => _automaticShowsSidebar;
  set automaticShowsSidebar(bool value) {
    if (value == _automaticShowsSidebar) return;
    _automaticShowsSidebar = value;
    notifyListeners();
  }

  /// Whether a regular-width view shows the sidebar beside the detail.
  @internal
  bool get showsSidebar => switch (_visibility) {
    GlassSplitViewVisibility.automatic => _automaticShowsSidebar,
    GlassSplitViewVisibility.all => true,
    _ => false,
  };

  /// The columns shown at regular width.
  GlassSplitViewVisibility get visibility => _visibility;
  set visibility(GlassSplitViewVisibility value) {
    if (value == _visibility) return;
    _visibility = value;
    notifyListeners();
  }

  /// The column shown at compact width.
  GlassSplitViewColumn get compactColumn => _compactColumn;
  set compactColumn(GlassSplitViewColumn value) {
    if (value == _compactColumn) return;
    _compactColumn = value;
    notifyListeners();
  }

  /// Shows [column]: at compact width it pushes (or pops to) it; at regular
  /// width it makes sure the column is visible.
  void showColumn(GlassSplitViewColumn column) {
    compactColumn = column;
    switch (column) {
      case GlassSplitViewColumn.sidebar:
        visibility = GlassSplitViewVisibility.all;
      case GlassSplitViewColumn.content:
        if (visibility == GlassSplitViewVisibility.detailOnly) {
          visibility = GlassSplitViewVisibility.doubleColumn;
        }
      case GlassSplitViewColumn.detail:
        break;
    }
  }

  /// The sidebar button's action: hides the sidebar, or shows it again.
  void toggleSidebar() {
    visibility = showsSidebar
        ? GlassSplitViewVisibility.detailOnly
        : GlassSplitViewVisibility.all;
  }
}
