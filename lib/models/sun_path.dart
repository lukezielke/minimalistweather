import 'weather.dart';

/// The time between a sunrise and a sunset, or during the night between a
/// sunset and a sunrise.
class SunPath {
  const SunPath({
    required this.isDay,
    required this.start,
    required this.end,
    this.progress,
  });

  /// The daylight of [day].
  SunPath.ofDay(DailyWeather day)
    : this(
        isDay: !day.sunNeverRises,
        start: day._hasSunrise ? day.sunrise : null,
        end: day._hasSunrise ? day.sunset : null,
      );

  /// The day or night at [moment].
  factory SunPath.at(Weather weather, DateTime moment) {
    final now = weather.localTime(moment);
    final today = weather.dayAt(moment);
    // In the far north, the sun can set after midnight, on the next day.
    for (final day in [?weather.dayBefore(moment), today]) {
      if (day.sunNeverRises || now.isBefore(day.sunrise)) continue;
      if (!now.isBefore(day.sunset)) continue;
      return day.sunNeverSets
          ? const SunPath(isDay: true, start: null, end: null, progress: 0.5)
          : SunPath._between(day.sunrise, day.sunset, now, isDay: true);
    }
    if (!today._hasSunrise) {
      return const SunPath(isDay: false, start: null, end: null, progress: 0.5);
    }
    const day = Duration(days: 1);
    if (now.isBefore(today.sunrise)) {
      final before = weather.dayBefore(moment);
      final sunset = before != null && before._hasSunrise
          ? before.sunset
          : today.sunset.subtract(day);
      return SunPath._between(sunset, today.sunrise, now, isDay: false);
    }
    final after = weather.daysAfter(moment).firstOrNull;
    final sunrise = after != null && after._hasSunrise
        ? after.sunrise
        : today.sunrise.add(day);
    return SunPath._between(today.sunset, sunrise, now, isDay: false);
  }

  SunPath._between(
    DateTime start,
    DateTime end,
    DateTime now, {
    required bool isDay,
  }) : this(
         isDay: isDay,
         start: start,
         end: end,
         progress:
             (now.difference(start).inSeconds / end.difference(start).inSeconds)
                 .clamp(0, 1),
       );

  final bool isDay;

  /// Both are null if the sun stays up or down all day.
  final DateTime? start;
  final DateTime? end;

  /// How much of the path is over, from 0 to 1. Null if it isn't today.
  final double? progress;
}

/// The API has no sunrise and sunset for days without them, but the same time
/// for both, or times that are 24 hours apart.
extension Daylight on DailyWeather {
  Duration get daylight {
    final duration = sunset.difference(sunrise);
    return duration.isNegative ? Duration.zero : duration;
  }

  bool get sunNeverRises => daylight == Duration.zero;
  bool get sunNeverSets => daylight >= const Duration(hours: 24);
  bool get _hasSunrise => !sunNeverRises && !sunNeverSets;
}
