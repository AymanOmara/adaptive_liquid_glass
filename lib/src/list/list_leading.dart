import 'package:flutter/widgets.dart';

import '../swipe/glass_swipe_actions.dart';
import 'glass_list_tile.dart';

/// Internal. A key for what wraps [row] in a list, from the row's own, so
/// the row's state follows it when rows come and go.
Key? listRowKey(Widget row) => switch (row.key) {
  final key? => ValueKey<Key>(key),
  null => null,
};

/// Internal. Whether [row] is a [GlassListTile] with a leading, looking
/// through a [GlassSwipeActions] around it, so a swipeable row's hairline
/// starts under its title as a plain row's does.
bool hasLeading(Widget row) {
  final tile = row is GlassSwipeActions ? row.child : row;
  return tile is GlassListTile && tile.leading != null;
}
