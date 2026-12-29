import '../models/air_quality.dart';
import '../models/weather_condition.dart';
import '../models/weather_story.dart';
import 'story_writer.dart';

class GermanWriter extends StoryWriter {
  const GermanWriter(super.units);

  @override
  String outlook(Outlook outlook) => switch (outlook) {
    DryNight(:final sky) =>
      'Eine ${_sky((kind: sky, isDay: false))}e, trockene Nacht.',
    DryWithChange(:final now, :final later) =>
      'Noch ${_sky(now)}, später ${_sky(later)}. Es bleibt trocken.',
    DryDay(:final sky, :final isWholeDay) =>
      '${isWholeDay ? 'Den ganzen Tag' : 'Heute weiterhin'} '
          '${_sky(sky)}${_andDry(sky)}.',
    MostlyWet(:final wet, next24Hours: true) =>
      'In den nächsten 24 Stunden meist ${_wet(wet)}.',
    MostlyWet(:final wet) => 'Fast den ganzen Tag ${_wet(wet)}.',
    WetUntil(:final wet, :final until, :final dryUntil?) =>
      '${capitalize(_wet(wet))} bis ${_time(until)}, '
          'danach trocken bis ${_time(dryUntil)}.',
    WetUntil(:final wet, :final until, :final then) =>
      '${capitalize(_wet(wet))} bis ${_time(until)}, danach ${_sky(then)}.',
    WetLater(:final now, :final wet, :final from, :final until, :final again) =>
      'Noch ${_sky(now)}. ${capitalize(_wet(wet))} '
          '${_day(from)}${_range(from, until)}'
          '${again ? ' und später noch einmal' : ''}.',
    WetSoon(:final now, :final wet, :final minutes, :final until) =>
      'Noch ${_sky(now)}. In etwa ${_minutes(minutes)} '
          '${switch (wet.kind) {
            WeatherKind.storm => 'beginnt ein Gewitter',
            WeatherKind.snow => 'beginnt es ${wet.isLittle ? 'leicht ' : ''}zu schneien',
            _ => 'beginnt es ${wet.isLittle ? 'leicht ' : ''}zu regnen',
          }}'
          '${until == null ? '' : ', bis ${_time(until)}'}.',
    DrySoon(:final kind, :final minutes, :final then) =>
      '${switch (kind) {
        WeatherKind.storm => 'Das Gewitter',
        WeatherKind.snow => 'Der Schneefall',
        _ => 'Der Regen',
      }} hört in etwa ${_minutes(minutes)} auf, danach ${_sky(then)}.',
    SlightChance(:final sky, :final kind) =>
      '${capitalize(_sky(sky))}, vielleicht '
          '${kind == WeatherKind.storm ? 'ein Gewitter' : 'etwas ${_noun(kind)}'}.',
    WetOnAndOff(:final sky, :final wet) =>
      '${capitalize(_sky(sky))}, immer wieder ${_wet(wet)}.',
    WetDuring(:final sky, :final wet, :final from, :final until) =>
      '${capitalize(_sky(sky))}, ${_wet(wet)} ${_range(from, until)}.',
  };

  @override
  String extra(Extra extra) => switch (extra) {
    StormWarning() => 'Bleib am besten drinnen.',
    FeelsCold(:final temperature) =>
      'Gefühlt ${_degrees(units.temperature(temperature))} Grad, '
          'zieh dich warm an.',
    TakeUmbrella() => 'Nimm einen Schirm mit.',
    PoorAir() => 'Die Luft ist gerade schlecht.',
    StrongWind() => 'Der Wind ist stark, nimm eine Jacke mit.',
    StrongSun() => 'Die Sonne ist stark, denk an Sonnencreme.',
    HighPollen(:final plant) => 'Viele ${_plant(plant)}pollen in der Luft.',
    TemperatureChange(:final isTomorrow) => _change(extra, isTomorrow),
  };

  String _change(TemperatureChange change, bool isTomorrow) {
    final difference =
        units.temperature(change.temperature) -
        units.temperature(change.reference);
    final degrees =
        '${_number(difference.abs())} Grad '
        '${difference > 0 ? 'wärmer' : 'kälter'}';
    return isTomorrow
        ? 'Morgen wird es $degrees.'
        : '${capitalize(degrees)} als gestern.';
  }

  @override
  String condition(WeatherCondition condition, {bool isDay = true}) =>
      switch (condition.code) {
        0 => isDay ? 'Sonnig' : 'Klar',
        1 => isDay ? 'Meist sonnig' : 'Meist klar',
        2 => 'Teils bewölkt',
        3 => 'Bewölkt',
        45 => 'Neblig',
        48 => 'Gefrierender Nebel',
        51 => 'Leichter Nieselregen',
        53 => 'Nieselregen',
        55 => 'Starker Nieselregen',
        56 || 57 => 'Gefrierender Nieselregen',
        61 => 'Leichter Regen',
        63 => 'Regen',
        65 => 'Starker Regen',
        66 || 67 => 'Gefrierender Regen',
        71 => 'Leichter Schneefall',
        73 => 'Schneefall',
        75 => 'Starker Schneefall',
        77 => 'Schneegriesel',
        80 => 'Leichte Schauer',
        81 => 'Schauer',
        82 => 'Starke Schauer',
        85 || 86 => 'Schneeschauer',
        95 => 'Gewitter',
        _ => 'Gewitter mit Hagel',
      };

  @override
  String day(WeatherCondition day, WeatherKind kind) {
    if (!kind.isWet) return capitalize(_sky((kind: kind, isDay: true)));
    return day.kind == kind ? condition(day) : _noun(kind);
  }

  @override
  String rain(
    ({WeatherKind kind, DateTime? from, DateTime? until})? rain,
    String Function(DateTime time) format,
  ) {
    if (rain == null) return 'Trocken';
    final noun = _noun(rain.kind);
    return switch ((rain.from, rain.until)) {
      (null, null) => noun,
      (null, final until?) => '$noun bis ${format(until)}',
      (final from?, null) => '$noun ab ${format(from)}',
      (final from?, final until?) =>
        '$noun von ${format(from)} bis ${format(until)}',
    };
  }

  String _sky(Sky sky) => switch (sky.kind) {
    WeatherKind.clear => sky.isDay ? 'sonnig' : 'klar',
    WeatherKind.partlyCloudy => 'teils bewölkt',
    WeatherKind.fog => 'neblig',
    _ => 'bewölkt',
  };

  String _andDry(Sky sky) => switch (sky.kind) {
    WeatherKind.clear || WeatherKind.partlyCloudy => ' und trocken',
    _ => ', aber trocken',
  };

  @override
  String wind(double degrees) {
    final direction = const [
      ...['Nord', 'Nordost', 'Ost', 'Südost'],
      ...['Süd', 'Südwest', 'West', 'Nordwest'],
    ][directionIndex(degrees)];
    return '${direction}wind';
  }

  String _wet(Wet wet) =>
      wet.isLittle ? 'etwas ${_noun(wet.kind)}' : _noun(wet.kind);

  String _noun(WeatherKind kind) => switch (kind) {
    WeatherKind.snow => 'Schnee',
    WeatherKind.storm => 'Gewitter',
    _ => 'Regen',
  };

  String _plant(Plant plant) => switch (plant) {
    Plant.alder => 'Erlen',
    Plant.birch => 'Birken',
    Plant.olive => 'Oliven',
    Plant.grass => 'Gräser',
    Plant.mugwort => 'Beifuß',
    Plant.ragweed => 'Ambrosia',
  };

  String _minutes(int minutes) => switch (roundMinutes(minutes)) {
    (:final minutes, halfHours: null) => '$minutes Minuten',
    (minutes: _, halfHours: 2) => 'einer Stunde',
    (minutes: _, halfHours: 3) => 'eineinhalb Stunden',
    _ => 'zwei Stunden',
  };

  /// With 24 hours, a time only needs a hint if it isn't today.
  String _day(SpokenTime from) => switch (from.hint) {
    TimeHint.tonight when from.time.hour < 6 => 'heute Nacht ',
    TimeHint.tomorrowMorning ||
    TimeHint.tomorrowNoon ||
    TimeHint.tomorrowAfternoon ||
    TimeHint.tomorrowEvening => 'morgen ',
    _ => '',
  };

  String _range(SpokenTime from, SpokenTime? until) {
    if (until == null) return 'ab ${_time(from)}';
    // "Von 16 bis 22 Uhr", but "von 20 Uhr bis Mitternacht".
    final start = from.time.hour == 0 || until.time.hour == 0
        ? _time(from)
        : '${from.time.hour}';
    return 'von $start bis ${_time(until)}';
  }

  String _time(SpokenTime spoken) =>
      spoken.time.hour == 0 ? 'Mitternacht' : '${spoken.time.hour} Uhr';

  String _degrees(int degrees) =>
      degrees < 0 ? 'minus ${_number(-degrees)}' : _number(degrees);

  String _number(int number) =>
      const [
        ...['null', 'ein', 'zwei', 'drei', 'vier', 'fünf', 'sechs', 'sieben'],
        ...['acht', 'neun', 'zehn', 'elf', 'zwölf'],
      ].elementAtOrNull(number) ??
      '$number';
}
