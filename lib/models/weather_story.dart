import 'air_quality.dart';
import 'weather.dart';
import 'weather_condition.dart';
import 'weather_warning.dart';
import 'wet_spell.dart';

// This file decides what is worth saying about the weather. How it is said is
// up to the writers in lib/text, as every language builds its own sentences.

/// The weather in one or two short sentences, and at most one [extra].
typedef Story = ({Outlook outlook, Extra? extra});

/// Rain, snow or thunderstorms. [isLittle] if it is less than a millimetre.
typedef Wet = ({WeatherKind kind, bool isLittle});

/// What the sky looks like without rain.
typedef Sky = ({WeatherKind kind, bool isDay});

/// A full hour, with a [hint] if the bare hour could be misunderstood.
typedef SpokenTime = ({DateTime time, TimeHint? hint});

enum TimeHint {
  morning,
  afternoon,
  evening,

  /// The coming evening, or the hours after midnight.
  tonight,
  tomorrowMorning,
  tomorrowNoon,
  tomorrowAfternoon,
  tomorrowEvening,
}

sealed class Outlook {
  const Outlook();
}

/// It stays dry until the next morning.
class DryNight extends Outlook {
  const DryNight(this.sky);
  final WeatherKind sky;
}

/// It stays dry, but the sky changes.
class DryWithChange extends Outlook {
  const DryWithChange(this.now, this.later);
  final Sky now;
  final Sky later;
}

/// It stays dry for [isWholeDay] or for the rest of it.
class DryDay extends Outlook {
  const DryDay(this.sky, {required this.isWholeDay});
  final Sky sky;
  final bool isWholeDay;
}

/// It is wet for most of a day, or of the [next24Hours].
class MostlyWet extends Outlook {
  const MostlyWet(this.wet, {required this.next24Hours});
  final Wet wet;
  final bool next24Hours;
}

/// It is wet from the start [until] some time, then the sky is [then] or it
/// only stays [dryUntil] the next rain.
class WetUntil extends Outlook {
  const WetUntil(this.wet, this.until, {required this.then, this.dryUntil});
  final Wet wet;
  final SpokenTime until;
  final Sky then;
  final SpokenTime? dryUntil;
}

/// It is dry now, and wet later.
class WetLater extends Outlook {
  const WetLater(
    this.now,
    this.wet, {
    required this.from,
    required this.until,
    required this.again,
  });
  final Sky now;
  final Wet wet;
  final SpokenTime from;

  /// Null if no end is in sight.
  final SpokenTime? until;

  /// Whether there is even more after that.
  final bool again;
}

/// It starts within [minutes].
class WetSoon extends Outlook {
  const WetSoon(this.now, this.wet, this.minutes, {required this.until});
  final Sky now;
  final Wet wet;
  final int minutes;
  final SpokenTime? until;
}

/// It stops within [minutes].
class DrySoon extends Outlook {
  const DrySoon(this.kind, this.minutes, {required this.then});
  final WeatherKind kind;
  final int minutes;
  final Sky then;
}

/// A dry day, but [kind] is not impossible.
class SlightChance extends Outlook {
  const SlightChance(this.sky, this.kind);
  final Sky sky;
  final WeatherKind kind;
}

/// Several wet periods during a day.
class WetOnAndOff extends Outlook {
  const WetOnAndOff(this.sky, this.wet);
  final Sky sky;
  final Wet wet;
}

/// One wet period during a day.
class WetDuring extends Outlook {
  const WetDuring(this.sky, this.wet, this.from, this.until);
  final Sky sky;
  final Wet wet;
  final SpokenTime from;

  /// Null if it lasts until the end of the day.
  final SpokenTime? until;
}

/// Advice, or something remarkable.
sealed class Extra {
  const Extra();
}

/// An official [warning]. [from] is null if it already applies. [until] is null
/// if no end is in sight, or if it is only known as [untilDay], because it is
/// further away than tomorrow.
class OfficialWarning extends Extra {
  const OfficialWarning(this.warning, {this.from, this.until, this.untilDay});
  final WeatherWarning warning;
  final SpokenTime? from;
  final SpokenTime? until;
  final DateTime? untilDay;
}

class StormWarning extends Extra {
  const StormWarning();
}

class FeelsCold extends Extra {
  const FeelsCold(this.temperature);
  final double temperature;
}

class TakeUmbrella extends Extra {
  const TakeUmbrella();
}

class PoorAir extends Extra {
  const PoorAir();
}

class StrongWind extends Extra {
  const StrongWind();
}

class StrongSun extends Extra {
  const StrongSun();
}

class HighPollen extends Extra {
  const HighPollen(this.plant);
  final Plant plant;
}

/// [temperature] is today's and [reference] yesterday's, or tomorrow's and
/// today's if [isTomorrow].
class TemperatureChange extends Extra {
  const TemperatureChange(
    this.temperature,
    this.reference, {
    required this.isTomorrow,
  });
  final double temperature;
  final double reference;
  final bool isTomorrow;
}

/// The weather that decides the background colour right now: rain or snow that
/// is falling or coming within twelve hours, else the current sky.
WeatherKind kindOfNext(List<HourlyWeather> hours) {
  final spell = WetSpell.find(hours).firstOrNull;
  if (spell != null && spell.start < 12) return spell.kind;
  return hours.first.condition.kind;
}

/// The weather that decides the colour of a whole day with these [hours].
///
/// The API only offers the worst weather of the day, which makes a sunny day
/// with a cloudy night cloudy.
WeatherKind kindOfDay(List<HourlyWeather> hours) {
  final spells = WetSpell.find(hours);
  return spells.isEmpty ? _mainSky(hours) : _mainKind(spells);
}

/// The weather in the 24 hours from [moment].
///
/// Rain can only be told to the minute if the weather was [loadedAt] a time
/// not long before.
Story storyOfNext(
  Weather weather,
  DateTime moment, {
  required DateTime loadedAt,
}) {
  final hours = weather.next24Hours(moment);
  final today = weather.dayAt(moment);
  final now = hours.first;
  final spells = WetSpell.find(hours);
  final isFresh =
      moment.difference(loadedAt) < const Duration(minutes: 30) &&
      !moment.isBefore(loadedAt);
  final wetKind = spells.isNotEmpty && spells.first.start < 12
      ? spells.first.kind
      : null;
  final air = weather.air?.next12Hours(weather.localTime(moment));

  return (
    outlook:
        (isFresh ? _outlookOfMinutes(weather, moment, hours, spells) : null) ??
        _outlookOfHours(hours, spells),
    extra:
        _officialWarning(weather, moment) ??
        _severeExtra(wetKind, now.feelsLike) ??
        ((air?.isPoorNow ?? false) ? const PoorAir() : null) ??
        _skyExtra(
          windSpeed: hours
              .take(12)
              .map((hour) => hour.windSpeed)
              .reduce((a, b) => a > b ? a : b),
          windGusts: strongestGust(hours.take(12)),
          uvIndex: now.isDay && now.time.hour < 16 ? today.uvIndexMax : null,
        ) ??
        (air?.highPollen == null ? null : HighPollen(air!.highPollen!)) ??
        _temperatureChange(weather, moment),
  );
}

/// The weather of a whole [day] with these [hours].
Story storyOfDay(DailyWeather day, List<HourlyWeather> hours) {
  final spells = WetSpell.find(hours);
  return (
    outlook: _outlookOfDay(day, hours, spells),
    extra:
        _severeExtra(
          spells.isEmpty ? null : _mainKind(spells),
          day.feelsLikeMax,
        ) ??
        _skyExtra(
          windSpeed: day.windSpeedMax,
          windGusts: day.windGustsMax,
          uvIndex: day.uvIndexMax,
        ),
  );
}

/// The first rain in [hours], for lists. Null if it stays dry.
///
/// `from` is null if it is already wet, `until` if no end is in sight.
({WeatherKind kind, DateTime? from, DateTime? until})? firstRain(
  List<HourlyWeather> hours,
) {
  final spell = WetSpell.find(hours).firstOrNull;
  if (spell == null) return null;
  return (
    kind: spell.kind,
    from: spell.start == 0 ? null : spell.startTime,
    until: spell.isOpen ? null : spell.endTime,
  );
}

/// Finds out from the quarters of an hour whether it starts or stops to rain
/// soon. Null if not, or if they contradict the hours.
Outlook? _outlookOfMinutes(
  Weather weather,
  DateTime moment,
  List<HourlyWeather> hours,
  List<WetSpell> spells,
) {
  const quarter = Duration(minutes: 15);
  const horizon = 120;
  // This long without rain counts as the end of it.
  const dryQuarters = 4;

  final spell = spells.firstOrNull;
  // The hours also decide the colour of the page.
  if (spell == null || spell.start > 3) return null;
  final now = weather.localTime(moment);
  final quarters = weather.quarters
      .where((q) => q.time.add(quarter).isAfter(now))
      .toList();
  if (quarters.isEmpty) return null;
  int minutesTo(QuarterHour q) => q.time.difference(now).inMinutes;

  if (quarters.first.isWet) {
    if (spell.start > 0) return null;
    for (var i = 1; i + dryQuarters <= quarters.length; i++) {
      final minutes = minutesTo(quarters[i]);
      if (minutes > horizon) return null;
      if (quarters.skip(i).take(dryQuarters).any((q) => q.isWet)) continue;
      final end = quarters[i].time;
      final after = hours.lastWhere((hour) => !hour.time.isAfter(end));
      return DrySoon(spell.kind, minutes, then: _skyOf(after));
    }
    return null;
  }
  final next = quarters.where((q) => q.isWet).firstOrNull;
  if (next == null || minutesTo(next) > horizon) return null;
  final isLong = spell.isOpen || spell.length > 12;
  return WetSoon(
    _skyOf(hours.first),
    _wetOf(spell),
    minutesTo(next),
    until: isLong || spell.endTime.difference(next.time).inMinutes < 60
        ? null
        : _spoken(spell.endTime, now: now, after: next.time),
  );
}

Outlook _outlookOfHours(List<HourlyWeather> hours, List<WetSpell> spells) {
  final now = hours.first;
  final spell = spells.firstOrNull;
  final later = spells.elementAtOrNull(1);
  if (spell == null) return _dryFromNow(hours);

  final wet = _wetOf(spell);
  if (spell.start == 0) {
    if (spell.length > 12) return MostlyWet(wet, next24Hours: true);
    return WetUntil(
      wet,
      _spoken(spell.endTime, now: now.time),
      then: _skyOf(hours[spell.end]),
      dryUntil: later == null || later.start >= 12
          ? null
          : _spoken(later.startTime, now: now.time, after: spell.endTime),
    );
  }
  final isLong = spell.isOpen || spell.length > 12;
  final from = _spoken(spell.startTime, now: now.time, isStart: true);
  final until = isLong
      ? null
      : _spoken(spell.endTime, now: now.time, after: spell.startTime);
  // "From nine until nine in the morning" would be hard to understand.
  final isOvernight =
      until?.hint == TimeHint.morning && _partOf(from.time) == TimeHint.evening;
  return WetLater(
    _skyOf(now),
    wet,
    from: isOvernight ? (time: from.time, hint: TimeHint.tonight) : from,
    until: until,
    again: !isLong && later != null,
  );
}

Outlook _dryFromNow(List<HourlyWeather> hours) {
  final now = hours.first;
  final hour = now.time.hour;
  if (!now.isDay && (hour >= 16 || hour < 4)) {
    return DryNight(_skyOf(now).kind);
  }
  final today = hours.where((h) => h.time.day == now.time.day).toList();
  final sky = _mainSky(today);
  if (now.isDay && now.condition.kind != sky) {
    return DryWithChange(_skyOf(now), (kind: sky, isDay: true));
  }
  return DryDay((
    kind: sky,
    isDay: today.any((hour) => hour.isDay),
  ), isWholeDay: hour < 12);
}

Outlook _outlookOfDay(
  DailyWeather day,
  List<HourlyWeather> hours,
  List<WetSpell> spells,
) {
  final Sky sky = (kind: _mainSky(hours), isDay: true);
  if (spells.isEmpty) {
    return day.condition.kind.isWet
        ? SlightChance(sky, day.condition.kind)
        : DryDay(sky, isWholeDay: true);
  }
  final amount = spells.fold(0.0, (sum, spell) => sum + spell.precipitation);
  final wet = _wet(_mainKind(spells), amount);
  final wetHours = spells.fold(0, (sum, spell) => sum + spell.length);
  if (wetHours > 12) return MostlyWet(wet, next24Hours: false);
  if (spells.length > 1) return WetOnAndOff(sky, wet);

  final spell = spells.single;
  if (spell.start == 0) {
    return WetUntil(wet, (
      time: spell.endTime,
      hint: _partOf(spell.endTime),
    ), then: sky);
  }
  return WetDuring(
    sky,
    wet,
    (time: spell.startTime, hint: _partOf(spell.startTime)),
    spell.isOpen
        ? null
        : (
            time: spell.endTime,
            hint: _isNear(spell.endTime, spell.startTime)
                ? null
                : _partOf(spell.endTime),
          ),
  );
}

Extra? _severeExtra(WeatherKind? wet, double feelsLike) {
  if (wet == WeatherKind.storm) return const StormWarning();
  if (feelsLike.round() <= -3) return FeelsCold(feelsLike);
  if (wet == WeatherKind.rain) return const TakeUmbrella();
  return null;
}

Extra? _skyExtra({
  required double windSpeed,
  required double? windGusts,
  required double? uvIndex,
}) {
  if (windSpeed >= 40 || (windGusts ?? 0) >= 60) return const StrongWind();
  if ((uvIndex ?? 0) >= 6) return const StrongSun();
  return null;
}

/// The strongest gust in [hours], or null if it is unknown.
double? strongestGust(Iterable<HourlyWeather> hours) => hours
    .map((hour) => hour.windGusts)
    .nonNulls
    .fold(null, (a, b) => a == null || b > a ? b : a);

/// The most important warning that applies within twelve hours.
OfficialWarning? _officialWarning(Weather weather, DateTime moment) {
  final soon = moment.add(const Duration(hours: 12));
  final warnings = warningsFrom(weather.warnings ?? const [], moment);
  final warning = warnings
      .where((warning) => warning.start.isBefore(soon))
      .firstOrNull;
  if (warning == null) return null;

  final now = weather.localTime(moment);
  // Full hours, rather a bit too long than too short.
  DateTime hourOf(DateTime t) => DateTime.utc(t.year, t.month, t.day, t.hour);
  final start = hourOf(weather.localTime(warning.start));
  final from = start.isAfter(now)
      ? _spoken(start, now: now, isStart: true)
      : null;
  // The next warning may take over where this one ends.
  var end = warning.end;
  final sameKind =
      warnings.where((other) => other.code == warning.code).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  for (final other in sameKind) {
    if (end == null) break;
    if (other.start.isAfter(end)) continue;
    final otherEnd = other.end;
    if (otherEnd == null || otherEnd.isAfter(end)) end = otherEnd;
  }
  if (end == null) return OfficialWarning(warning, from: from);

  final until = hourOf(
    weather.localTime(end).add(const Duration(minutes: 59, seconds: 59)),
  );
  // Midnight belongs to the day before it.
  final last = until.subtract(const Duration(minutes: 1));
  final today = DateTime.utc(now.year, now.month, now.day);
  final lastDay = DateTime.utc(last.year, last.month, last.day);
  final days = lastDay.difference(today).inDays;
  if (days > 1 || days == 1 && until.hour == 0) {
    return OfficialWarning(warning, from: from, untilDay: lastDay);
  }
  return OfficialWarning(
    warning,
    from: from,
    until: _spoken(until, now: now, after: from?.time),
  );
}

/// Compares today with yesterday. Late in the day, tomorrow is more
/// interesting.
Extra? _temperatureChange(Weather weather, DateTime moment) {
  final isTomorrow = weather.localTime(moment).hour >= 16;
  final today = weather.dayAt(moment);
  final day = isTomorrow ? weather.daysAfter(moment).firstOrNull : today;
  final reference = isTomorrow ? today : weather.dayBefore(moment);
  if (day == null || reference == null) return null;
  final (a, b) = (day.temperatureMax, reference.temperatureMax);
  if ((a.round() - b.round()).abs() < 3) return null;
  return TemperatureChange(a, b, isTomorrow: isTomorrow);
}

/// Up to six hours ahead, everybody understands the bare hour.
bool _isNear(DateTime time, DateTime reference) =>
    time.difference(reference) <= const Duration(hours: 6);

/// Adds a hint to [time] if it is needed for somebody who hears it [now], and
/// has just heard of the time [after].
SpokenTime _spoken(
  DateTime time, {
  required DateTime now,
  DateTime? after,
  bool isStart = false,
}) {
  if (_isNear(time, after ?? now)) return (time: time, hint: null);
  final isToday = time.day == now.day;
  final part = _partOf(time);
  if (isToday) {
    return (time: time, hint: part == TimeHint.evening ? .tonight : part);
  }
  // Midnight belongs to the evening before it.
  if (time.hour == 0) return (time: time, hint: null);
  if (isStart && time.hour < 6) return (time: time, hint: .tonight);
  if (!isStart && time.hour < 12) return (time: time, hint: .morning);
  return (
    time: time,
    hint: switch (time.hour) {
      < 12 => .tomorrowMorning,
      12 => .tomorrowNoon,
      < 18 => .tomorrowAfternoon,
      _ => .tomorrowEvening,
    },
  );
}

/// Null for noon and midnight, which have their own words.
TimeHint? _partOf(DateTime time) => switch (time.hour) {
  0 || 12 => null,
  < 12 => .morning,
  < 18 => .afternoon,
  _ => .evening,
};

/// The most common dry sky, by day if there is any daylight.
WeatherKind _mainSky(List<HourlyWeather> hours) {
  final dry = hours.where((hour) => !hour.condition.kind.isWet).toList();
  final daylight = dry.where((hour) => hour.isDay).toList();
  final counts = <WeatherKind, int>{};
  for (final hour in daylight.isEmpty ? dry : daylight) {
    counts.update(hour.condition.kind, (n) => n + 1, ifAbsent: () => 1);
  }
  if (counts.isEmpty) return WeatherKind.cloudy;
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// An unlikely shower still means clouds.
Sky _skyOf(HourlyWeather hour) => (
  kind: hour.condition.kind.isWet ? WeatherKind.cloudy : hour.condition.kind,
  isDay: hour.isDay,
);

/// The worst or else the most common kind of several spells.
WeatherKind _mainKind(List<WetSpell> spells) {
  int hoursOf(WeatherKind kind) => spells
      .where((spell) => spell.kind == kind)
      .fold(0, (sum, spell) => sum + spell.length);
  if (hoursOf(WeatherKind.storm) > 0) return WeatherKind.storm;
  return hoursOf(WeatherKind.snow) > hoursOf(WeatherKind.rain)
      ? WeatherKind.snow
      : WeatherKind.rain;
}

Wet _wetOf(WetSpell spell) => _wet(spell.kind, spell.precipitation);

Wet _wet(WeatherKind kind, double millimetres) =>
    (kind: kind, isLittle: millimetres < 1 && kind != WeatherKind.storm);
