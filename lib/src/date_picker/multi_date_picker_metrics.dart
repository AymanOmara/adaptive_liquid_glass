/// Spacing for `GlassMultiDatePicker`'s Material path. The glass path is
/// an inline `GlassCalendar.multiple` and takes its geometry from
/// `DatePickerMetrics`. These values follow Material 3's chip spacing;
/// they are not measured from an Android picker, as Material has none
/// for several separate days.
abstract final class MultiDatePickerMetrics {
  /// The gap between the picked days' chips, across and down.
  static const double chipSpacing = 8;

  /// The gap between the chips and the add button.
  static const double addGap = 4;
}
