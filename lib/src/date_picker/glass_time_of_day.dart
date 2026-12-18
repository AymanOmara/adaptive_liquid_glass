import 'package:flutter/foundation.dart' show immutable;

/// A time of day, hour and minute, for [showGlassTimePicker].
///
/// The package's own type rather than Material's `TimeOfDay`, because
/// `package:flutter/material.dart` and `package:material_ui` each have a
/// `TimeOfDay` and an app may use either. Convert at the edge:
///
/// ```dart
/// final picked = await showGlassTimePicker(
///   context: context,
///   initialTime: GlassTimeOfDay(hour: t.hour, minute: t.minute),
/// );
/// if (picked != null) t = TimeOfDay(hour: picked.hour, minute: picked.minute);
/// ```
@immutable
class GlassTimeOfDay implements Comparable<GlassTimeOfDay> {
  /// [hour] is 0 to 23, [minute] 0 to 59.
  const GlassTimeOfDay({required this.hour, required this.minute})
    : assert(hour >= 0 && hour < 24, 'hour is 0 to 23'),
      assert(minute >= 0 && minute < 60, 'minute is 0 to 59');

  /// The hour and minute of [time].
  GlassTimeOfDay.fromDateTime(DateTime time)
    : hour = time.hour,
      minute = time.minute;

  /// The time now.
  factory GlassTimeOfDay.now() => GlassTimeOfDay.fromDateTime(DateTime.now());

  /// 0 to 23.
  final int hour;

  /// 0 to 59.
  final int minute;

  /// Minutes since midnight.
  int get inMinutes => hour * 60 + minute;

  /// This time on the day of [date].
  DateTime on(DateTime date) =>
      DateTime(date.year, date.month, date.day, hour, minute);

  @override
  int compareTo(GlassTimeOfDay other) => inMinutes.compareTo(other.inMinutes);

  @override
  bool operator ==(Object other) =>
      other is GlassTimeOfDay && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
