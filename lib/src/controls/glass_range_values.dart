import 'package:material_ui/material_ui.dart' show RangeValues;

/// The two values of a `GlassRangeSlider`, its start and end.
///
/// ```dart
/// GlassRangeSlider(
///   values: const GlassRangeValues(9, 17),
///   min: 0,
///   max: 24,
///   onChanged: (v) => setState(() => hours = v),
/// )
/// ```
///
/// It is `material_ui`'s `RangeValues` under a name of its own, so a file
/// that also imports `package:flutter/material.dart` (whose `RangeValues`
/// is a different class) gets no clash. Code that imports `material_ui`
/// can keep writing `RangeValues`: the two names are the same type.
typedef GlassRangeValues = RangeValues;
