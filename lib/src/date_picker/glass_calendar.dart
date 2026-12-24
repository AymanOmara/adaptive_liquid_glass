import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show DateUtils, DefaultMaterialLocalizations, MaterialLocalizations;

import '../core/glass_colors.dart';
import '../core/glass_system_colors.dart';
import '../core/ios_text.dart';
import 'date_picker_metrics.dart';
import 'date_picker_wheel_metrics.dart';

/// A month calendar as iOS 26's compact date picker shows it: the month,
/// paging arrows, weekday initials and the days, the selected one on a
/// blue circle. `GlassDatePicker` shows it inline in its graphical style
/// and in a popover in its compact style.
///
/// ```dart
/// GlassCalendar(
///   selected: date,
///   firstDate: DateTime(2020),
///   lastDate: DateTime(2030),
///   onSelected: (d) => setState(() => date = d),
/// )
/// ```
///
/// [GlassCalendar.range] picks a range instead: the ends on blue
/// circles joined by a lighter band that wraps per week row.
/// [GlassCalendar.multiple] picks any set of days, as SwiftUI's
/// `MultiDatePicker` does.
class GlassCalendar extends StatefulWidget {
  /// Creates a calendar showing [selected]'s month.
  const GlassCalendar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.firstDate,
    required this.lastDate,
    this.showWeekNumbers = false,
    this.firstDayOfWeek,
    this.inline = false,
  }) : assert(
         firstDayOfWeek == null || (firstDayOfWeek >= 0 && firstDayOfWeek < 7),
         'firstDayOfWeek is 0 (Sunday) to 6 (Saturday)',
       ),
       rangeStart = null,
       rangeEnd = null,
       onRangeChanged = null,
       selectedDays = null,
       onDaysChanged = null;

  /// Creates a calendar that picks a range from [rangeStart] to
  /// [rangeEnd], as iOS draws one: both ends on blue circles and a
  /// lighter capsule joining the days between, wrapping per week row.
  ///
  /// A tap with no start, after a complete range or before the start
  /// begins a new range at the tapped day; any other tap ends it there
  /// (the start itself gives a one-day range). [onRangeChanged] receives
  /// the new start and end (null until the end is picked); the calendar
  /// shows what its parent passes back. It opens on [rangeStart]'s month,
  /// or today's within the bounds.
  const GlassCalendar.range({
    super.key,
    required this.rangeStart,
    this.rangeEnd,
    required GlassCalendarRangeChanged this.onRangeChanged,
    required this.firstDate,
    required this.lastDate,
    this.showWeekNumbers = false,
    this.firstDayOfWeek,
    this.inline = false,
  }) : assert(
         firstDayOfWeek == null || (firstDayOfWeek >= 0 && firstDayOfWeek < 7),
         'firstDayOfWeek is 0 (Sunday) to 6 (Saturday)',
       ),
       assert(
         rangeEnd == null || rangeStart != null,
         'rangeEnd needs a rangeStart',
       ),
       selected = rangeStart ?? firstDate,
       onSelected = _ignore,
       selectedDays = null,
       onDaysChanged = null;

  /// Creates a calendar that picks any set of days, as SwiftUI's
  /// `MultiDatePicker` draws it: each picked day on a solid blue circle
  /// with a white number (estimated, not measured).
  ///
  /// A tap on a day adds it, a tap on a picked day removes it.
  /// [onDaysChanged] receives the new set, each day at midnight; the
  /// calendar shows what its parent passes back. It opens on the earliest
  /// of [selectedDays]' months, or today's within the bounds.
  const GlassCalendar.multiple({
    super.key,
    required Set<DateTime> this.selectedDays,
    required ValueChanged<Set<DateTime>> this.onDaysChanged,
    required this.firstDate,
    required this.lastDate,
    this.showWeekNumbers = false,
    this.firstDayOfWeek,
    this.inline = false,
  }) : assert(
         firstDayOfWeek == null || (firstDayOfWeek >= 0 && firstDayOfWeek < 7),
         'firstDayOfWeek is 0 (Sunday) to 6 (Saturday)',
       ),
       selected = firstDate,
       onSelected = _ignore,
       rangeStart = null,
       rangeEnd = null,
       onRangeChanged = null;

  static void _ignore(DateTime _) {}

  /// The picked days, in [GlassCalendar.multiple]; only their dates
  /// count. Null in the other calendars.
  final Set<DateTime>? selectedDays;

  /// Called in [GlassCalendar.multiple] with the set a tap makes; null in
  /// the other calendars.
  final ValueChanged<Set<DateTime>>? onDaysChanged;

  /// The range's first day, in [GlassCalendar.range]; null before one is
  /// picked.
  final DateTime? rangeStart;

  /// The range's last day, in [GlassCalendar.range]; null until it is
  /// picked.
  final DateTime? rangeEnd;

  /// Called in [GlassCalendar.range] with the range a tap makes; null in
  /// the single-day calendar.
  final GlassCalendarRangeChanged? onRangeChanged;

  /// The selected day; in [GlassCalendar.range], the start (or
  /// [firstDate] before one is picked).
  final DateTime selected;

  /// Called with the tapped day.
  final ValueChanged<DateTime> onSelected;

  /// The earliest selectable day.
  final DateTime firstDate;

  /// The latest selectable day.
  final DateTime lastDate;

  /// Whether a column of ISO week numbers leads each row (estimated
  /// layout).
  final bool showWeekNumbers;

  /// The weekday leading each row: 0 for Sunday to 6 for Saturday, as
  /// `MaterialLocalizations.firstDayOfWeekIndex` counts
  /// (`DateTime.monday % 7` is Monday). Null follows the locale.
  final int? firstDayOfWeek;

  /// Whether to lay out as SwiftUI's inline `.graphical` picker: filling
  /// the available width with 44-pt rows and circles, rather than the
  /// compact picker's 320-pt popover calendar.
  final bool inline;

  @override
  State<GlassCalendar> createState() => _GlassCalendarState();
}

/// Receives a [GlassCalendar.range]'s new [start] and [end]; [end] is
/// null until the range's last day is picked.
typedef GlassCalendarRangeChanged = void Function(
  DateTime start,
  DateTime? end,
);

class _GlassCalendarState extends State<GlassCalendar> {
  late DateTime _month = _initialMonth();

  bool get _isRange => widget.onRangeChanged != null;

  bool get _isMultiple => widget.onDaysChanged != null;

  /// The picked days of [GlassCalendar.multiple], at midnight.
  Set<DateTime> get _days => {
    for (final d in widget.selectedDays ?? const <DateTime>{}) _day(d),
  };

  DateTime _initialMonth() {
    var d = widget.selected;
    final days = _days;
    if (_isMultiple && days.isNotEmpty) {
      d = days.reduce((a, b) => a.isBefore(b) ? a : b);
    } else if ((_isRange && widget.rangeStart == null) || _isMultiple) {
      d = _day(DateTime.now());
      final first = _day(widget.firstDate);
      final last = _day(widget.lastDate);
      if (d.isBefore(first)) d = first;
      if (d.isAfter(last)) d = last;
    }
    return DateTime(d.year, d.month);
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void didUpdateWidget(GlassCalendar old) {
    super.didUpdateWidget(old);
    if (!_isMultiple) _followSelection(old);
    // New bounds may leave the month on show with no day to tap.
    if (widget.firstDate != old.firstDate || widget.lastDate != old.lastDate) {
      final first = DateTime(widget.firstDate.year, widget.firstDate.month);
      final last = DateTime(widget.lastDate.year, widget.lastDate.month);
      if (_month.isBefore(first)) _month = first;
      if (_month.isAfter(last)) _month = last;
    }
  }

  /// Turns to the month of a selection (or range start) the parent moves.
  void _followSelection(GlassCalendar old) {
    final now = _isRange ? widget.rangeStart : widget.selected;
    final was = old.onRangeChanged != null ? old.rangeStart : old.selected;
    if (now != null && (was == null || _day(now) != _day(was))) {
      _month = DateTime(now.year, now.month);
    }
  }

  DateTime? get _start =>
      widget.rangeStart == null ? null : _day(widget.rangeStart!);

  DateTime? get _end => widget.rangeEnd == null ? null : _day(widget.rangeEnd!);

  void _tap(DateTime day) {
    final onDays = widget.onDaysChanged;
    if (onDays != null) {
      final days = _days;
      if (!days.remove(day)) days.add(day);
      return onDays(days);
    }
    final onRange = widget.onRangeChanged;
    if (onRange == null) return widget.onSelected(day);
    final start = _start;
    if (start == null || _end != null || day.isBefore(start)) {
      onRange(day, null);
    } else {
      onRange(start, day);
    }
  }

  /// Whether [d] is an end of the range, a picked day of
  /// [GlassCalendar.multiple], or the selected day.
  bool _isEnd(DateTime d, DateTime selected) => _isMultiple
      ? _days.contains(d)
      : _isRange
      ? d == _start || d == _end
      : d == selected;

  /// Whether [d] lies within a complete range, ends included.
  bool _inRange(DateTime d) {
    final start = _start, end = _end;
    return start != null &&
        end != null &&
        !d.isBefore(start) &&
        !d.isAfter(end);
  }

  bool _selectable(DateTime d) =>
      !d.isBefore(_day(widget.firstDate)) && !d.isAfter(_day(widget.lastDate));

  void _page(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  /// Whether the month [by] away still reaches towards the bounds.
  bool _canPage(int by) {
    final next = DateTime(_month.year, _month.month + by);
    final bound = by < 0 ? widget.firstDate : widget.lastDate;
    final month = DateTime(bound.year, bound.month);
    return by < 0 ? !next.isBefore(month) : !next.isAfter(month);
  }

  /// The short weekday name of [date]. Cupertino localizations give it on
  /// its own; without them it is the medium date up to its comma.
  String _weekdayName(MaterialLocalizations l10n, DateTime date) {
    final cupertino = Localizations.of<CupertinoLocalizations>(
      context,
      CupertinoLocalizations,
    );
    if (cupertino == null) return l10n.formatMediumDate(date).split(',').first;
    final day = cupertino.datePickerDayOfMonth(1);
    final both = cupertino.datePickerDayOfMonth(1, date.weekday).trim();
    return both.endsWith(day)
        ? both.substring(0, both.length - day.length).trim()
        : both;
  }

  /// The ISO-8601 week number of [d]'s week: the week of its Thursday,
  /// counted from the year's first Monday. In UTC, so a daylight-saving
  /// hour cannot shorten a day.
  static int _isoWeek(DateTime d) {
    final thursday = DateTime.utc(d.year, d.month, d.day + 3 - (d.weekday - 1));
    return 1 + thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7;
  }

  /// A week row's leading week-number cell; [start] is the day of the
  /// month in its first cell (zero or negative for a leading blank). The
  /// row's fourth day decides the week, whichever weekday leads it.
  Widget _weekNumber(MaterialLocalizations l10n, int start, Color colour) =>
      SizedBox(
        width: DatePickerWheelMetrics.weekNumberWidth,
        child: Center(
          child: ExcludeSemantics(
            child: Text(
              l10n.formatDecimal(
                _isoWeek(DateTime(_month.year, _month.month, start + 3)),
              ),
              style: IOSText.style(
                DatePickerMetrics.weekdayFontSize,
                color: colour,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n =
        Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ??
        const DefaultMaterialLocalizations();
    Color resolve(Color c) => CupertinoDynamicColor.resolve(c, context);
    final label = resolve(GlassColors.label);
    final blue = resolve(GlassSystemColors.blue);
    final first = widget.firstDayOfWeek ?? l10n.firstDayOfWeekIndex;
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);
    // DateTime.weekday: Monday 1 ... Sunday 7; the index: Sunday 0.
    final lead = (DateTime(_month.year, _month.month).weekday % 7 - first) % 7;
    final today = _day(DateTime.now());
    final selected = _day(widget.selected);
    // Weekday names of a known week (2026-10-04 is a Sunday).
    final weekdays = [
      for (var i = 0; i < 7; i++)
        _weekdayName(
          l10n,
          DateTime(2026, 10, 4 + (first + i) % 7),
        ).toUpperCase(),
    ];
    final cells = <Widget>[
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var d = 1; d <= daysInMonth; d++)
        _dayCell(
          DateTime(_month.year, _month.month, d),
          isSelected: _isEnd(DateTime(_month.year, _month.month, d), selected),
          inRange: _inRange(DateTime(_month.year, _month.month, d)),
          isToday: DateTime(_month.year, _month.month, d) == today,
          label: label,
          blue: blue,
          text: l10n.formatDecimal(d),
          semanticLabel: l10n.formatFullDate(
            DateTime(_month.year, _month.month, d),
          ),
        ),
    ];
    final inline = widget.inline;
    final header = Row(
      children: [
        if (inline) const SizedBox(width: DatePickerMetrics.inlineInset),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  l10n.formatMonthYear(_month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: IOSText.style(
                    DatePickerMetrics.headerFontSize,
                    weight: FontWeight.w600,
                    color: label,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(CupertinoIcons.chevron_right, size: 15, color: blue),
            ],
          ),
        ),
        if (inline) ...[
          // Two adjacent 43.33-pt buttons, chevrons centred; UIKit lets
          // the last overhang the edge so its ink sits 8 pt in, so it is
          // trimmed here to end at the edge with the same ink position.
          _arrow(
            CupertinoIcons.chevron_left,
            -1,
            label,
            l10n.previousMonthTooltip,
            width: DatePickerMetrics.inlineArrowWidth,
          ),
          _arrow(
            CupertinoIcons.chevron_right,
            1,
            label,
            l10n.nextMonthTooltip,
            width:
                DatePickerMetrics.inlineArrowWidth / 2 +
                _inlineChevron / 2 +
                DatePickerMetrics.inlineInset,
          ),
        ] else ...[
          const SizedBox(width: 8),
          _arrow(
            CupertinoIcons.chevron_left,
            -1,
            label,
            l10n.previousMonthTooltip,
          ),
          const SizedBox(width: 16),
          _arrow(CupertinoIcons.chevron_right, 1, label, l10n.nextMonthTooltip),
        ],
      ],
    );
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (inline)
          SizedBox(height: DatePickerMetrics.inlineHeaderHeight, child: header)
        else
          header,
        const SizedBox(height: DatePickerMetrics.inlineWeekdayGap),
        Row(
          children: [
            if (widget.showWeekNumbers)
              const SizedBox(
                width: DatePickerWheelMetrics.weekNumberWidth,
                child: Center(child: Text('')),
              ),
            for (final w in weekdays)
              Expanded(
                child: Center(
                  // Long names (Arabic's) shrink to their column; the box
                  // inside keeps the row's height out of the scaling.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      height: inline
                          ? DatePickerMetrics.inlineWeekdayHeight
                          : null,
                      child: Center(
                        widthFactor: 1,
                        child: Text(
                          w,
                          maxLines: 1,
                          style: IOSText.style(
                            DatePickerMetrics.weekdayFontSize,
                            weight: FontWeight.w600,
                            // Measured inline: secondaryLabel.
                            color: resolve(
                              inline
                                  ? GlassColors.secondaryLabel
                                  : GlassColors.tertiaryLabel,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: inline ? 1 : 4),
        for (var r = 0; r * 7 < cells.length; r++)
          SizedBox(
            height: inline
                ? DatePickerMetrics.inlineRow
                : DatePickerMetrics.row,
            child: _rangeBand(
              r * 7 - lead + 1,
              daysInMonth,
              blue,
              Row(
                children: [
                  if (widget.showWeekNumbers)
                    _weekNumber(
                      l10n,
                      r * 7 - lead + 1,
                      resolve(GlassColors.tertiaryLabel),
                    ),
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: r * 7 + c < cells.length
                          ? cells[r * 7 + c]
                          : const SizedBox(),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
    if (inline) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(
          top: DatePickerMetrics.inlineTop,
        ),
        child: body,
      );
    }
    return SizedBox(
      width: DatePickerMetrics.calendarWidth,
      child: Padding(
        padding: const EdgeInsets.all(DatePickerMetrics.calendarPadding),
        child: body,
      ),
    );
  }

  /// The inline arrows' chevron width (measured 15.33).
  static const double _inlineChevron = 15.33;

  double get _selection => widget.inline
      ? DatePickerMetrics.inlineSelection
      : DatePickerMetrics.selection;

  /// Puts the lighter capsule behind a week row's in-range days: from
  /// the first such day's circle to the last's, so it ends under the
  /// endpoints' circles and wraps at the row's edges. [start] is the day
  /// of the month in the row's first cell, as in [_weekNumber].
  Widget _rangeBand(int start, int daysInMonth, Color blue, Widget row) {
    int? from, to;
    for (var c = 0; c < 7; c++) {
      final d = start + c;
      if (d < 1 || d > daysInMonth) continue;
      if (_inRange(DateTime(_month.year, _month.month, d))) {
        from ??= c;
        to = c;
      }
    }
    if (from == null || to == null || from == to) return row;
    final lead = widget.showWeekNumbers
        ? DatePickerWheelMetrics.weekNumberWidth
        : 0.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final column = (constraints.maxWidth - lead) / 7;
        final inset = _selection / 2;
        return Stack(
          children: [
            PositionedDirectional(
              start: lead + column * (from! + 0.5) - inset,
              width: column * (to! - from) + _selection,
              top: (constraints.maxHeight - _selection) / 2,
              height: _selection,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: blue.withValues(alpha: DatePickerMetrics.rangeAlpha),
                ),
              ),
            ),
            Positioned.fill(child: row),
          ],
        );
      },
    );
  }

  Widget _arrow(
    IconData icon,
    int by,
    Color colour,
    String label, {
    double? width,
  }) {
    final enabled = _canPage(by);
    if (!enabled) {
      colour = CupertinoDynamicColor.resolve(
        GlassColors.tertiaryLabel,
        context,
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => _page(by) : null,
        child: width == null
            ? Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(icon, size: 20, color: colour),
              )
            : SizedBox(
                width: width,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start:
                          (DatePickerMetrics.inlineArrowWidth -
                              _inlineChevron) /
                          2,
                    ),
                    child: Icon(icon, size: 20, color: colour),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _dayCell(
    DateTime day, {
    required bool isSelected,
    required bool isToday,
    bool inRange = false,
    required Color label,
    required Color blue,
    required String text,
    required String semanticLabel,
  }) {
    final enabled = _selectable(day);
    // Measured (iOS 26.4): a selected day other than today takes a
    // blue-tinted circle and a blue number; today, or a range's ends,
    // the solid circle and a white number. A multiple calendar's picked
    // days take the solid circle too (estimated).
    final solid = isSelected && (isToday || _isRange || _isMultiple);
    final tinted = isSelected && !solid;
    final colour = solid
        ? GlassColors.white
        : tinted
        ? blue
        : !enabled
        ? CupertinoDynamicColor.resolve(GlassColors.tertiaryLabel, context)
        : isToday
        ? blue
        : label;
    return Semantics(
      button: true,
      label: semanticLabel,
      selected: isSelected || inRange,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => _tap(day) : null,
        child: Center(
          child: Container(
            width: _selection,
            height: _selection,
            alignment: Alignment.center,
            decoration: isSelected
                ? ShapeDecoration(
                    shape: const CircleBorder(),
                    color: solid
                        ? blue
                        : blue.withValues(
                            alpha: DatePickerMetrics.selectedTintAlpha,
                          ),
                  )
                : null,
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  text,
                  style: IOSText.style(
                    DatePickerMetrics.dayFontSize,
                    weight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: colour,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
