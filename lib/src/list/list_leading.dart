import 'package:flutter/widgets.dart';

import '../disclosure/glass_disclosure_group.dart';
import '../swipe/glass_swipe_actions.dart';
import 'glass_list_tile.dart';
import 'glass_toggle_list_tile.dart';

/// Internal. A key for what wraps [row] in a list, from the row's own, so
/// the row's state follows it when rows come and go.
Key? listRowKey(Widget row) => switch (row.key) {
  final key? => ValueKey<Key>(key),
  null => null,
};

/// Internal. Whether [row] is a list row with a leading (a tile, a toggle
/// tile or a disclosure group), looking through a [GlassSwipeActions]
/// around it, so its hairline starts under its title.
bool hasLeading(Widget row) => switch (row) {
  GlassSwipeActions(:final child) => hasLeading(child),
  GlassListTile(:final leading) ||
  GlassToggleListTile(:final leading) ||
  GlassDisclosureGroup(:final leading) => leading != null,
  _ => false,
};
