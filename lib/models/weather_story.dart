import 'weather.dart';
import 'weather_condition.dart';
import 'wet_spell.dart';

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

/// Names the weather of a whole [day] in a few words, for lists.
String summarizeDay(DailyWeather day, List<HourlyWeather> hours) {
  final kind = kindOfDay(hours);
  if (!kind.isWet) return _capitalize(_skyWord(kind, isDay: true));
  return day.condition.kind == kind
      ? day.condition.description
      : _capitalize(_kindNoun(kind));
}

/// Tells the weather of the next [hours] in one or two short sentences.
String describeNext(List<HourlyWeather> hours, DailyWeather today) {
  final now = hours.first;
  final spells = WetSpell.find(hours);
  final spell = spells.firstOrNull;
  final later = spells.elementAtOrNull(1);

  final String text;
  if (spell == null) {
    text = _dryFromNow(hours);
  } else if (spell.start == 0) {
    final wet = _capitalize(_noun(spell));
    if (spell.length > 12) {
      text = '$wet for most of the next 24 hours.';
    } else {
      final end = _hour(spell.endTime);
      // Much later, the bare hour would be ambiguous.
      text = later == null || later.start >= 12
          ? '$wet until $end, then ${_adjective(hours[spell.end])}.'
          : '$wet until $end, then dry until ${_hour(later.startTime)}.';
    }
  } else {
    final wet = _capitalize(_noun(spell));
    final from = '${_hour(spell.startTime)}${_whenFrom(now.time, spell)}';
    final until = spell.isOpen || spell.length > 12
        ? ' onwards'
        : ' until ${_hour(spell.endTime)}${later == null ? '' : ' and again later'}';
    text = '${_capitalize(_adjective(now))} for now. $wet from $from$until.';
  }

  return text +
      _tip(
        feelsLike: now.feelsLike,
        wet: spell != null && spell.start < 12 ? spell.kind : null,
        windSpeed: hours
            .take(12)
            .map((hour) => hour.windSpeed)
            .reduce((a, b) => a > b ? a : b),
        uvIndex: now.isDay && now.time.hour < 16 ? today.uvIndexMax : null,
      );
}

/// Tells the weather of a whole [day] in one or two short sentences.
String describeDay(DailyWeather day, List<HourlyWeather> hours) {
  final spells = WetSpell.find(hours);
  final spell = spells.firstOrNull;
  final sky = _capitalize(_skyWord(_mainSky(hours), isDay: true));
  final wetHours = spells.fold(0, (sum, spell) => sum + spell.length);
  final wet = spells.isEmpty
      ? ''
      : _amountOf(
          _mainKind(spells),
          spells.fold(0, (sum, spell) => sum + spell.precipitation),
        );

  final String text;
  if (spell == null) {
    text = day.condition.kind.isWet
        ? '$sky, with a slight chance of ${_kindNoun(day.condition.kind)}.'
        : '$sky${_andDry(_mainSky(hours))} all day.';
  } else if (wetHours > 12) {
    text = '${_capitalize(wet)} for most of the day.';
  } else if (spells.length > 1) {
    text = '$sky, with $wet on and off.';
  } else if (spell.start == 0) {
    text =
        '${_capitalize(wet)} until '
        '${_hour(spell.endTime)}${_partOfDay(spell.endTime)}, '
        'then ${sky.toLowerCase()}.';
  } else {
    final from = '${_hour(spell.startTime)}${_partOfDay(spell.startTime)}';
    final until = spell.isOpen ? 'onwards' : 'until ${_hour(spell.endTime)}';
    text = '$sky, with $wet from $from $until.';
  }

  return text +
      _tip(
        feelsLike: day.feelsLikeMax,
        wet: spells.isEmpty ? null : _mainKind(spells),
        windSpeed: day.windSpeedMax,
        uvIndex: day.uvIndexMax,
      );
}

/// Sums up the next [hours] in a few words, for lists.
String summarizeNext(List<HourlyWeather> hours) {
  final spell = WetSpell.find(hours).firstOrNull;
  if (spell == null) return 'Dry';
  final wet = _capitalize(_kindNoun(spell.kind));
  if (spell.start == 0) {
    return spell.isOpen ? wet : '$wet until ${formatTime(spell.endTime)}';
  }
  final from = '$wet from ${formatTime(spell.startTime)}';
  return spell.isOpen ? from : '$from to ${formatTime(spell.endTime)}';
}

/// Formats [time] like 07:05.
String formatTime(DateTime time) =>
    '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

String _dryFromNow(List<HourlyWeather> hours) {
  final now = hours.first;
  final hour = now.time.hour;
  if (!now.isDay && (hour >= 16 || hour < 4)) {
    return 'A ${_adjective(now)}, dry night.';
  }
  final today = hours.where((h) => h.time.day == now.time.day).toList();
  final sky = _mainSky(today);
  final isDay = today.any((hour) => hour.isDay);
  if (now.isDay && now.condition.kind != sky) {
    return '${_capitalize(_adjective(now))} for now, '
        'later ${_skyWord(sky, isDay: true)}. It stays dry.';
  }
  final span = hour < 12 ? 'all day' : 'for the rest of the day';
  return '${_capitalize(_skyWord(sky, isDay: isDay))}${_andDry(sky)} $span.';
}

/// At most one piece of advice, the most important one.
String _tip({
  required double feelsLike,
  required WeatherKind? wet,
  required double windSpeed,
  required double? uvIndex,
}) {
  final cold = feelsLike.round();
  if (wet == WeatherKind.storm) return ' Stay indoors if you can.';
  if (cold <= -3) {
    return ' It feels like minus ${_number(-cold)}, so dress warmly.';
  }
  if (wet == WeatherKind.rain) return ' Take an umbrella.';
  if (windSpeed >= 40) return ' The wind is strong, so take a jacket.';
  if ((uvIndex ?? 0) >= 6) return ' The sun is strong, so use sunscreen.';
  return '';
}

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

String _adjective(HourlyWeather hour) =>
    _skyWord(hour.condition.kind, isDay: hour.isDay);

String _skyWord(WeatherKind kind, {required bool isDay}) => switch (kind) {
  WeatherKind.clear => isDay ? 'sunny' : 'clear',
  WeatherKind.partlyCloudy => 'partly cloudy',
  WeatherKind.fog => 'foggy',
  // An unlikely shower still means clouds.
  WeatherKind.cloudy ||
  WeatherKind.rain ||
  WeatherKind.snow ||
  WeatherKind.storm => 'cloudy',
};

String _andDry(WeatherKind sky) => switch (sky) {
  WeatherKind.clear || WeatherKind.partlyCloudy => ' and dry',
  _ => ', but dry',
};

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

String _noun(WetSpell spell) => _amountOf(spell.kind, spell.precipitation);

String _amountOf(WeatherKind kind, double millimetres) {
  final noun = _kindNoun(kind);
  return millimetres < 1 && kind != WeatherKind.storm ? 'a little $noun' : noun;
}

String _kindNoun(WeatherKind kind) => switch (kind) {
  WeatherKind.snow => 'snow',
  WeatherKind.storm => 'thunderstorms',
  _ => 'rain',
};

/// Says which day or part of the day [spell] starts in, where the bare hour
/// would be ambiguous.
String _whenFrom(DateTime now, WetSpell spell) {
  final start = spell.startTime;
  if (start.day == now.day) return spell.start < 12 ? '' : _partOfDay(start);
  if (start.hour == 0) return '';
  if (start.hour < 6) return ' tonight';
  if (start.hour == 12) return ' tomorrow';
  return ' tomorrow ${_partName(start)}';
}

String _partOfDay(DateTime time) =>
    time.hour % 12 == 0 ? '' : ' in the ${_partName(time)}';

String _partName(DateTime time) => switch (time.hour) {
  < 12 => 'morning',
  < 18 => 'afternoon',
  _ => 'evening',
};

String _hour(DateTime time) => switch (time.hour) {
  0 => 'midnight',
  12 => 'noon',
  final hour => _number(hour % 12),
};

String _number(int number) =>
    const [
      ...['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven'],
      ...['eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen'],
      ...['fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen', 'twenty'],
    ].elementAtOrNull(number) ??
    '$number';

String _capitalize(String text) => text[0].toUpperCase() + text.substring(1);
