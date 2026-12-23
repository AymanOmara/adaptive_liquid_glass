import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show
        DateUtils,
        DefaultMaterialLocalizations,
        Icons,
        InputChip,
        MaterialLocalizations,
        TextButton,
        showDatePicker;

import '../core/effective_glass_mode.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import 'glass_calendar.dart';
import 'multi_date_picker_metrics.dart';

/// SwiftUI's `MultiDatePicker`: a calendar where any set of days can be
/// picked, each on a blue circle. A tap adds a day, a second tap removes
/// it.
///
/// ```dart
/// GlassMultiDatePicker(
///   value: visits,
///   firstDate: DateTime(2026),
///   lastDate: DateTime(2027),
///   onChanged: (days) => setState(() => visits = days),
/// )
/// ```
///
/// [onChanged] receives the new set, each day at midnight. For days in a
/// row, `GlassDateRangePicker` is the better fit.
///
/// On the Material path, which has no calendar for separate days, the
/// picked days are deletable chips in date order with a button that
/// opens `showDatePicker` to add one more.
class GlassMultiDatePicker extends StatelessWidget {
  /// Creates a picker for several separate days.
  const GlassMultiDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.firstDayOfWeek,
    this.mode,
  });

  /// The picked days; only their dates count.
  final Set<DateTime> value;

  /// Called with each new set; null disables the picker.
  final ValueChanged<Set<DateTime>>? onChanged;

  /// The earliest day that can be picked.
  final DateTime firstDate;

  /// The latest day that can be picked.
  final DateTime lastDate;

  /// The weekday leading the calendar's rows, 0 (Sunday) to 6
  /// (Saturday); null follows the locale. See
  /// [GlassCalendar.firstDayOfWeek].
  final int? firstDayOfWeek;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  @override
  Widget build(BuildContext context) => GlassModeBuilder(
    mode: mode,
    builder: (context, effective) => effective == EffectiveGlassMode.material
        ? _MaterialMultiDatePicker(picker: this)
        : IgnorePointer(
            ignoring: onChanged == null,
            child: GlassCalendar.multiple(
              selectedDays: value,
              onDaysChanged: (days) => onChanged?.call(days),
              firstDate: firstDate,
              lastDate: lastDate,
              firstDayOfWeek: firstDayOfWeek,
              inline: true,
            ),
          ),
  );
}

class _MaterialMultiDatePicker extends StatelessWidget {
  const _MaterialMultiDatePicker({required this.picker});

  final GlassMultiDatePicker picker;

  Set<DateTime> get _days => {
    for (final d in picker.value) DateUtils.dateOnly(d),
  };

  Future<void> _add(BuildContext context) async {
    final days = _days;
    final first = DateUtils.dateOnly(picker.firstDate);
    final last = DateUtils.dateOnly(picker.lastDate);
    var today = DateUtils.dateOnly(DateTime.now());
    if (today.isBefore(first)) today = first;
    if (today.isAfter(last)) today = last;
    // The initial day must be selectable: step to the next free one, else
    // back to the last free one.
    var initial = today;
    while (days.contains(initial) && initial.isBefore(last)) {
      initial = DateUtils.addDaysToDate(initial, 1);
    }
    if (days.contains(initial)) initial = today;
    while (days.contains(initial) && initial.isAfter(first)) {
      initial = DateUtils.addDaysToDate(initial, -1);
    }
    if (days.contains(initial)) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      selectableDayPredicate: (d) => !days.contains(DateUtils.dateOnly(d)),
    );
    if (picked == null) return;
    picker.onChanged?.call({...days, DateUtils.dateOnly(picked)});
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ??
        const DefaultMaterialLocalizations();
    final days = _days.toList()..sort();
    final enabled = picker.onChanged != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (days.isNotEmpty)
          Wrap(
            spacing: MultiDatePickerMetrics.chipSpacing,
            runSpacing: MultiDatePickerMetrics.chipSpacing,
            children: [
              for (final d in days)
                InputChip(
                  label: Text(l10n.formatMediumDate(d)),
                  isEnabled: enabled,
                  onDeleted: enabled
                      ? () => picker.onChanged?.call(_days..remove(d))
                      : null,
                ),
            ],
          ),
        const SizedBox(height: MultiDatePickerMetrics.addGap),
        TextButton.icon(
          onPressed: enabled ? () => _add(context) : null,
          icon: const Icon(Icons.add),
          label: Text(l10n.datePickerHelpText),
        ),
      ],
    );
  }
}
