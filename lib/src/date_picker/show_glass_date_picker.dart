import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show
        DateTimeRange,
        DateUtils,
        MaterialLocalizations,
        TimeOfDay,
        showDatePicker,
        showDateRangePicker,
        showTimePicker;

import '../button/glass_button.dart';
import '../button/glass_button_metrics_scope.dart';
import '../button/glass_button_shape.dart';
import '../button/glass_button_style.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_text.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../platform/glass_platform.dart';
import '../sheet/show_glass_sheet.dart';
import '../toolbar/toolbar_metrics.dart';
import 'date_picker_metrics.dart';
import 'glass_calendar.dart';
import 'glass_date_picker_mode.dart';
import 'glass_date_picker_style.dart';
import 'glass_date_wheel.dart';
import 'glass_time_of_day.dart';

/// Asks for a date and completes with it, or with null when the picker
/// is dismissed: the glass counterpart of Material's [showDatePicker].
///
/// ```dart
/// final date = await showGlassDatePicker(
///   context: context,
///   initialDate: DateTime.now(),
///   firstDate: DateTime(2020),
///   lastDate: DateTime(2030),
/// );
/// ```
///
/// On the glass path it is an iOS 26 sheet sized to its content, like a
/// SwiftUI `DatePicker` presented with `.sheet`: an xmark close button
/// leading the header, [helpText] as its title, and below them the
/// [GlassCalendar] ([GlassDatePickerStyle.graphical], the default; also
/// [GlassDatePickerStyle.compact], which has no capsule to show here) or
/// the [GlassDateWheel] ([GlassDatePickerStyle.wheel]). Picking a day in
/// the calendar completes at once, as the compact picker's calendar
/// closes on a pick; the wheels settle on every turn, so they add a
/// prominent checkmark (Done) that completes with their value. The close
/// button, a tap outside or a drag down complete with null.
///
/// [firstDayOfWeek] (0 for Sunday to 6 for Saturday, as
/// `MaterialLocalizations.firstDayOfWeekIndex` counts; null follows the
/// locale) and [showWeekNumbers] shape the calendar. [locale] overrides
/// the app's locale for the picker; [helpText] titles it. [cancelText]
/// and [confirmText] are what assistive tech reads for the close button
/// ("Close" by default) and the checkmark ("Done").
///
/// On the Material path it is [showDatePicker] with the same dates,
/// labels and [locale], whatever the [style]. Material's calendar has
/// no first-day setting, so there [firstDayOfWeek] does not apply and the
/// locale decides. The date completes without a time on both paths.
Future<DateTime?> showGlassDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  GlassDatePickerStyle style = GlassDatePickerStyle.graphical,
  int? firstDayOfWeek,
  bool showWeekNumbers = false,
  String? helpText,
  String? cancelText,
  String? confirmText,
  Locale? locale,
  GlassRenderMode? mode,
}) async {
  assert(!lastDate.isBefore(firstDate), 'lastDate must not precede firstDate');
  assert(
    !DateUtils.dateOnly(initialDate).isBefore(DateUtils.dateOnly(firstDate)) &&
        !DateUtils.dateOnly(initialDate).isAfter(DateUtils.dateOnly(lastDate)),
    'initialDate must lie between firstDate and lastDate',
  );
  assert(
    firstDayOfWeek == null || (firstDayOfWeek >= 0 && firstDayOfWeek < 7),
    'firstDayOfWeek is 0 (Sunday) to 6 (Saturday)',
  );
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      locale: locale,
    );
  }
  final picked = await showGlassSheet<DateTime>(
    context: context,
    mode: mode,
    builder: (context) {
      final sheet = _DatePickerSheet(
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        wheel: style == GlassDatePickerStyle.wheel,
        firstDayOfWeek: firstDayOfWeek,
        showWeekNumbers: showWeekNumbers,
        helpText: helpText,
        cancelText: cancelText,
        confirmText: confirmText,
        mode: mode,
      );
      return locale == null
          ? sheet
          : Localizations.override(
              context: context,
              locale: locale,
              child: sheet,
            );
    },
  );
  return picked == null ? null : DateUtils.dateOnly(picked);
}

/// The glass date picker sheet's content: the header and the calendar or
/// wheels.
class _DatePickerSheet extends StatefulWidget {
  const _DatePickerSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.wheel,
    required this.firstDayOfWeek,
    required this.showWeekNumbers,
    required this.helpText,
    required this.cancelText,
    required this.confirmText,
    required this.mode,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool wheel;
  final int? firstDayOfWeek;
  final bool showWeekNumbers;
  final String? helpText;
  final String? cancelText;
  final String? confirmText;
  final GlassRenderMode? mode;

  @override
  State<_DatePickerSheet> createState() => _DatePickerSheetState();
}

class _DatePickerSheetState extends State<_DatePickerSheet> {
  late DateTime _value = widget.initialDate;

  @override
  Widget build(BuildContext context) => _SheetFrame(
    helpText: widget.helpText,
    cancelText: widget.cancelText,
    confirmText: widget.confirmText,
    mode: widget.mode,
    showDone: widget.wheel,
    onDone: () => Navigator.of(context).pop(_value),
    child: widget.wheel
        ? Padding(
            padding: const EdgeInsetsDirectional.only(
              top: DatePickerMetrics.sheetPadding,
            ),
            child: GlassDateWheel(
              value: _value,
              firstDate: widget.firstDate,
              lastDate: widget.lastDate,
              pickerMode: GlassDatePickerMode.date,
              mode: widget.mode,
              onChanged: (d) => setState(() => _value = d),
            ),
          )
        : GlassCalendar(
            selected: widget.initialDate,
            firstDate: widget.firstDate,
            lastDate: widget.lastDate,
            firstDayOfWeek: widget.firstDayOfWeek,
            showWeekNumbers: widget.showWeekNumbers,
            onSelected: (d) => Navigator.of(context).pop(d),
          ),
  );
}

/// Asks for a range of dates and completes with it, or with null when
/// the picker is dismissed: the glass counterpart of Material's
/// [showDateRangePicker].
///
/// ```dart
/// final range = await showGlassDateRangePicker(
///   context: context,
///   firstDate: DateTime(2020),
///   lastDate: DateTime(2030),
/// );
/// ```
///
/// On the glass path it is the sheet [showGlassDatePicker] presents,
/// holding a [GlassCalendar.range]: the first tap picks the start, the
/// second the end (the same day gives a one-day range), and a tap before
/// the start, or after a complete range, starts again. The ends sit on
/// blue circles joined by a lighter band. The prominent checkmark
/// (Done) completes with the range and is disabled until both ends are
/// picked; the close button, a tap outside or a drag down complete with
/// null. [initialRange] is selected when the sheet opens.
///
/// [firstDayOfWeek], [helpText], [cancelText], [confirmText] and
/// [locale] work as in [showGlassDatePicker]. On the Material path it is
/// [showDateRangePicker] with the same dates, labels and [locale]; there
/// [firstDayOfWeek] does not apply. The range's days complete without a
/// time on both paths.
Future<DateTimeRange?> showGlassDateRangePicker({
  required BuildContext context,
  DateTimeRange? initialRange,
  required DateTime firstDate,
  required DateTime lastDate,
  int? firstDayOfWeek,
  String? helpText,
  String? cancelText,
  String? confirmText,
  Locale? locale,
  GlassRenderMode? mode,
}) async {
  assert(!lastDate.isBefore(firstDate), 'lastDate must not precede firstDate');
  assert(
    initialRange == null ||
        (!DateUtils.dateOnly(initialRange.start)
                .isBefore(DateUtils.dateOnly(firstDate)) &&
            !DateUtils.dateOnly(initialRange.end)
                .isAfter(DateUtils.dateOnly(lastDate))),
    'initialRange must lie between firstDate and lastDate',
  );
  assert(
    firstDayOfWeek == null || (firstDayOfWeek >= 0 && firstDayOfWeek < 7),
    'firstDayOfWeek is 0 (Sunday) to 6 (Saturday)',
  );
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    return showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      locale: locale,
    );
  }
  final picked = await showGlassSheet<DateTimeRange>(
    context: context,
    mode: mode,
    builder: (context) {
      final sheet = _DateRangePickerSheet(
        initialRange: initialRange,
        firstDate: firstDate,
        lastDate: lastDate,
        firstDayOfWeek: firstDayOfWeek,
        helpText: helpText,
        cancelText: cancelText,
        confirmText: confirmText,
        mode: mode,
      );
      return locale == null
          ? sheet
          : Localizations.override(
              context: context,
              locale: locale,
              child: sheet,
            );
    },
  );
  return picked == null ? null : DateUtils.datesOnly(picked);
}

/// The glass date range picker sheet's content: the header and the range
/// calendar.
class _DateRangePickerSheet extends StatefulWidget {
  const _DateRangePickerSheet({
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
    required this.firstDayOfWeek,
    required this.helpText,
    required this.cancelText,
    required this.confirmText,
    required this.mode,
  });

  final DateTimeRange? initialRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final int? firstDayOfWeek;
  final String? helpText;
  final String? cancelText;
  final String? confirmText;
  final GlassRenderMode? mode;

  @override
  State<_DateRangePickerSheet> createState() => _DateRangePickerSheetState();
}

class _DateRangePickerSheetState extends State<_DateRangePickerSheet> {
  late DateTime? _start = widget.initialRange?.start;
  late DateTime? _end = widget.initialRange?.end;

  @override
  Widget build(BuildContext context) {
    final start = _start, end = _end;
    return _SheetFrame(
      helpText: widget.helpText,
      cancelText: widget.cancelText,
      confirmText: widget.confirmText,
      mode: widget.mode,
      showDone: true,
      onDone: start == null || end == null
          ? null
          : () =>
                Navigator.of(context)
                    .pop(DateTimeRange(start: start, end: end)),
      child: GlassCalendar.range(
        rangeStart: start,
        rangeEnd: end,
        firstDate: widget.firstDate,
        lastDate: widget.lastDate,
        firstDayOfWeek: widget.firstDayOfWeek,
        onRangeChanged: (s, e) => setState(() {
          _start = s;
          _end = e;
        }),
      ),
    );
  }
}

/// Asks for a time of day and completes with it, or with null when the
/// picker is dismissed: the glass counterpart of Material's
/// [showTimePicker].
///
/// ```dart
/// final time = await showGlassTimePicker(
///   context: context,
///   initialTime: const GlassTimeOfDay(hour: 5, minute: 30),
///   helpText: 'Morning reminder',
/// );
/// ```
///
/// On the glass path it is a sheet holding the hour and minute wheels of
/// [GlassDateWheel] (and AM/PM in a 12-hour locale), under a header with
/// a close button, [helpText] and a prominent checkmark (Done) that
/// completes with the time. The wheels follow
/// `MediaQuery.alwaysUse24HourFormat` unless [use24HourFormat] says
/// otherwise, and mirror in a right-to-left locale as UIDatePicker does.
/// [minuteInterval] (which must divide 60) steps the minutes, and
/// [initialTime] is rounded down to it.
///
/// On the Material path it is [showTimePicker] with the same labels; there
/// [use24HourFormat] overrides the MediaQuery the dial reads, and
/// [minuteInterval] does not apply.
Future<GlassTimeOfDay?> showGlassTimePicker({
  required BuildContext context,
  required GlassTimeOfDay initialTime,
  String? helpText,
  String? cancelText,
  String? confirmText,
  bool? use24HourFormat,
  int minuteInterval = 1,
  bool useRootNavigator = true,
  GlassRenderMode? mode,
}) async {
  assert(
    minuteInterval > 0 && 60 % minuteInterval == 0,
    'minuteInterval must divide 60',
  );
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: initialTime.hour,
        minute: initialTime.minute,
      ),
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      useRootNavigator: useRootNavigator,
      builder: use24HourFormat == null
          ? null
          : (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(alwaysUse24HourFormat: use24HourFormat),
              child: child!,
            ),
    );
    return time == null
        ? null
        : GlassTimeOfDay(hour: time.hour, minute: time.minute);
  }
  // Any day will do: only its time is read back.
  final day = DateTime(2000);
  final start = day.add(
    Duration(
      hours: initialTime.hour,
      minutes: initialTime.minute - initialTime.minute % minuteInterval,
    ),
  );
  final picked = await showGlassSheet<DateTime>(
    context: context,
    useRootNavigator: useRootNavigator,
    mode: mode,
    builder: (context) => _TimePickerSheet(
      initial: start,
      first: day,
      last: day.add(const Duration(hours: 23, minutes: 59)),
      helpText: helpText,
      cancelText: cancelText,
      confirmText: confirmText,
      use24HourFormat: use24HourFormat,
      minuteInterval: minuteInterval,
      mode: mode,
    ),
  );
  return picked == null ? null : GlassTimeOfDay.fromDateTime(picked);
}

class _TimePickerSheet extends StatefulWidget {
  const _TimePickerSheet({
    required this.initial,
    required this.first,
    required this.last,
    required this.helpText,
    required this.cancelText,
    required this.confirmText,
    required this.use24HourFormat,
    required this.minuteInterval,
    required this.mode,
  });

  final DateTime initial;
  final DateTime first;
  final DateTime last;
  final String? helpText;
  final String? cancelText;
  final String? confirmText;
  final bool? use24HourFormat;
  final int minuteInterval;
  final GlassRenderMode? mode;

  @override
  State<_TimePickerSheet> createState() => _TimePickerSheetState();
}

class _TimePickerSheetState extends State<_TimePickerSheet> {
  late DateTime _value = widget.initial;

  @override
  Widget build(BuildContext context) => _SheetFrame(
    helpText: widget.helpText,
    cancelText: widget.cancelText,
    confirmText: widget.confirmText,
    mode: widget.mode,
    showDone: true,
    onDone: () => Navigator.of(context).pop(_value),
    child: Padding(
      padding: const EdgeInsetsDirectional.only(
        top: DatePickerMetrics.sheetPadding,
      ),
      child: GlassDateWheel(
        value: _value,
        firstDate: widget.first,
        lastDate: widget.last,
        pickerMode: GlassDatePickerMode.time,
        minuteInterval: widget.minuteInterval,
        use24HourFormat: widget.use24HourFormat,
        mode: widget.mode,
        onChanged: (d) => setState(() => _value = d),
      ),
    ),
  );
}

/// The date picker sheets' frame: an xmark close button leading the
/// header, the title, a prominent checkmark (Done) when [showDone]
/// (disabled while [onDone] is null), and [child] below them.
class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.helpText,
    required this.cancelText,
    required this.confirmText,
    required this.mode,
    required this.showDone,
    required this.onDone,
    required this.child,
  });

  final String? helpText;
  final String? cancelText;
  final String? confirmText;
  final GlassRenderMode? mode;
  final bool showDone;
  final VoidCallback? onDone;
  final Widget child;

  Widget _button({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    GlassButtonStyle style = GlassButtonStyle.glass,
  }) => GlassButtonMetricsScope(
    metrics: ToolbarMetrics.single,
    child: GlassButton.icon(
      onPressed: onPressed,
      icon: icon,
      style: style,
      shape: GlassButtonShape.circle,
      mode: mode,
      semanticLabel: label,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<MaterialLocalizations>(
      context,
      MaterialLocalizations,
    );
    final close = _button(
      icon: CupertinoIcons.xmark,
      label: cancelText ?? l10n?.closeButtonLabel ?? 'Close',
      onPressed: () => Navigator.of(context).pop(),
    );
    // Without a Done button an empty circle's width keeps the title
    // centred.
    final done = showDone
        ? _button(
            icon: CupertinoIcons.checkmark,
            // Material has no "Done": other languages read its "OK".
            label:
                confirmText ??
                (l10n == null ||
                        Localizations.localeOf(context).languageCode == 'en'
                    ? 'Done'
                    : l10n.okButtonLabel),
            style: GlassButtonStyle.glassProminent,
            onPressed: onDone,
          )
        : const SizedBox(width: ToolbarMetrics.height);
    final title = helpText;
    return Padding(
      padding: const EdgeInsetsDirectional.all(DatePickerMetrics.sheetPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // As in a navigation bar, the buttons keep their size at any
              // text size.
              MediaQuery.withNoTextScaling(child: close),
              Expanded(
                child: title == null
                    ? const SizedBox()
                    : Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: IOSText.style(
                            DatePickerMetrics.headerFontSize,
                            weight: FontWeight.w600,
                            color: CupertinoDynamicColor.resolve(
                              GlassColors.label,
                              context,
                            ),
                          ),
                        ),
                      ),
              ),
              MediaQuery.withNoTextScaling(child: done),
            ],
          ),
          // A phone on its side has less height than a month needs.
          Flexible(
            child: SingleChildScrollView(
              primary: false,
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }
}
