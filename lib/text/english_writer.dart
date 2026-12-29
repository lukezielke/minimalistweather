import '../models/air_quality.dart';
import '../models/weather_condition.dart';
import '../models/weather_story.dart';
import 'story_writer.dart';

class EnglishWriter extends StoryWriter {
  const EnglishWriter(super.units);

  @override
  String outlook(Outlook outlook) => switch (outlook) {
    DryNight(:final sky) => 'A ${_sky((kind: sky, isDay: false))}, dry night.',
    DryWithChange(:final now, :final later) =>
      '${capitalize(_sky(now))} for now, later ${_sky(later)}. It stays dry.',
    DryDay(:final sky, :final isWholeDay) =>
      '${capitalize(_sky(sky))}${_andDry(sky)} '
          '${isWholeDay ? 'all day' : 'for the rest of the day'}.',
    MostlyWet(:final wet, :final next24Hours) =>
      '${capitalize(_wet(wet))} for most of the '
          '${next24Hours ? 'next 24 hours' : 'day'}.',
    WetUntil(:final wet, :final until, :final dryUntil?) =>
      '${capitalize(_wet(wet))} until ${_time(until)}, '
          'then dry until ${_time(dryUntil)}.',
    WetUntil(:final wet, :final until, :final then) =>
      '${capitalize(_wet(wet))} until ${_time(until)}, then ${_sky(then)}.',
    WetLater(:final now, :final wet, :final from, :final until, :final again) =>
      '${capitalize(_sky(now))} for now. '
          '${capitalize(_wet(wet))} from ${_time(from)} '
          '${until == null ? 'onwards' : 'until ${_time(until)}'}'
          '${again ? ' and again later' : ''}.',
    WetSoon(:final now, :final wet, :final minutes, :final until) =>
      '${capitalize(_sky(now))} for now. ${capitalize(_wet(wet))} '
          '${wet.kind == WeatherKind.storm ? 'start' : 'starts'} '
          'in about ${_minutes(minutes)}'
          '${until == null ? '' : ' and ${wet.kind == WeatherKind.storm ? 'last' : 'lasts'} '
                    'until ${_time(until)}'}.',
    DrySoon(:final kind, :final minutes, :final then) =>
      '${capitalize(_noun(kind))} '
          '${kind == WeatherKind.storm ? 'stop' : 'stops'} '
          'in about ${_minutes(minutes)}, then ${_sky(then)}.',
    SlightChance(:final sky, :final kind) =>
      '${capitalize(_sky(sky))}, with a slight chance of ${_noun(kind)}.',
    WetOnAndOff(:final sky, :final wet) =>
      '${capitalize(_sky(sky))}, with ${_wet(wet)} on and off.',
    WetDuring(:final sky, :final wet, :final from, :final until) =>
      '${capitalize(_sky(sky))}, with ${_wet(wet)} from ${_time(from)} '
          '${until == null ? 'onwards' : 'until ${_time(until)}'}.',
  };

  @override
  String extra(Extra extra) => switch (extra) {
    StormWarning() => 'Stay indoors if you can.',
    FeelsCold(:final temperature) =>
      'It feels like ${_degrees(units.temperature(temperature))}, '
          'so dress warmly.',
    TakeUmbrella() => 'Take an umbrella.',
    PoorAir() => 'The air is poor right now.',
    StrongWind() => 'The wind is strong, so take a jacket.',
    StrongSun() => 'The sun is strong, so use sunscreen.',
    HighPollen(:final plant) => 'Lots of ${_plant(plant)} pollen in the air.',
    TemperatureChange(:final isTomorrow) => _change(extra, isTomorrow),
  };

  String _change(TemperatureChange change, bool isTomorrow) {
    final difference =
        units.temperature(change.temperature) -
        units.temperature(change.reference);
    final degrees =
        '${_number(difference.abs())} degrees '
        '${difference > 0 ? 'warmer' : 'colder'}';
    return isTomorrow
        ? 'Tomorrow gets $degrees.'
        : '${capitalize(degrees)} than yesterday.';
  }

  @override
  String condition(WeatherCondition condition, {bool isDay = true}) =>
      switch (condition.code) {
        0 => isDay ? 'Sunny' : 'Clear',
        1 => isDay ? 'Mostly sunny' : 'Mostly clear',
        2 => 'Partly cloudy',
        3 => 'Cloudy',
        45 => 'Foggy',
        48 => 'Freezing fog',
        51 => 'Light drizzle',
        53 => 'Drizzle',
        55 => 'Heavy drizzle',
        56 || 57 => 'Freezing drizzle',
        61 => 'Light rain',
        63 => 'Rain',
        65 => 'Heavy rain',
        66 || 67 => 'Freezing rain',
        71 => 'Light snow',
        73 => 'Snow',
        75 => 'Heavy snow',
        77 => 'Snow grains',
        80 => 'Light showers',
        81 => 'Showers',
        82 => 'Heavy showers',
        85 || 86 => 'Snow showers',
        95 => 'Thunderstorm',
        _ => 'Thunderstorm, hail',
      };

  @override
  String day(WeatherCondition day, WeatherKind kind) {
    if (!kind.isWet) return capitalize(_sky((kind: kind, isDay: true)));
    return day.kind == kind ? condition(day) : capitalize(_noun(kind));
  }

  @override
  String rain(
    ({WeatherKind kind, DateTime? from, DateTime? until})? rain,
    String Function(DateTime time) format,
  ) {
    if (rain == null) return 'Dry';
    return [
      capitalize(_noun(rain.kind)),
      if (rain.from case final from?) 'from ${format(from)}',
      if (rain.until case final until?)
        '${rain.from == null ? 'until' : 'to'} ${format(until)}',
    ].join(' ');
  }

  @override
  String wind(double degrees) {
    final direction = const [
      ...['North', 'North-east', 'East', 'South-east'],
      ...['South', 'South-west', 'West', 'North-west'],
    ][directionIndex(degrees)];
    return '$direction wind';
  }

  String _sky(Sky sky) => switch (sky.kind) {
    WeatherKind.clear => sky.isDay ? 'sunny' : 'clear',
    WeatherKind.partlyCloudy => 'partly cloudy',
    WeatherKind.fog => 'foggy',
    _ => 'cloudy',
  };

  String _andDry(Sky sky) => switch (sky.kind) {
    WeatherKind.clear || WeatherKind.partlyCloudy => ' and dry',
    _ => ', but dry',
  };

  String _wet(Wet wet) =>
      wet.isLittle ? 'a little ${_noun(wet.kind)}' : _noun(wet.kind);

  String _noun(WeatherKind kind) => switch (kind) {
    WeatherKind.snow => 'snow',
    WeatherKind.storm => 'thunderstorms',
    _ => 'rain',
  };

  String _plant(Plant plant) => plant.name;

  String _minutes(int minutes) => switch (roundMinutes(minutes)) {
    (:final minutes, halfHours: null) => '$minutes minutes',
    (minutes: _, halfHours: 2) => 'an hour',
    (minutes: _, halfHours: 3) => 'an hour and a half',
    _ => 'two hours',
  };

  String _time(SpokenTime spoken) {
    final hour = switch (spoken.time.hour) {
      0 => 'midnight',
      12 => 'noon',
      final hour => _number(hour % 12),
    };
    return switch (spoken.hint) {
      null => hour,
      TimeHint.morning => '$hour in the morning',
      TimeHint.afternoon => '$hour in the afternoon',
      TimeHint.evening => '$hour in the evening',
      TimeHint.tonight => '$hour tonight',
      TimeHint.tomorrowMorning => '$hour tomorrow morning',
      TimeHint.tomorrowNoon => '$hour tomorrow',
      TimeHint.tomorrowAfternoon => '$hour tomorrow afternoon',
      TimeHint.tomorrowEvening => '$hour tomorrow evening',
    };
  }

  String _degrees(int degrees) =>
      degrees < 0 ? 'minus ${_number(-degrees)}' : _number(degrees);

  String _number(int number) =>
      const [
        ...['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven'],
        ...['eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen'],
        ...['fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen'],
        ...['nineteen', 'twenty'],
      ].elementAtOrNull(number) ??
      '$number';
}
