import 'weather.dart';
import 'weather_condition.dart';

/// A period of rain, snow or thunderstorms within a list of hours.
class WetSpell {
  const WetSpell._(this.hours, this.start, this.end);

  /// Finds all wet spells in [hours]. A single dry hour doesn't end a spell.
  static List<WetSpell> find(List<HourlyWeather> hours) {
    final spells = <WetSpell>[];
    int? start;
    var end = 0;
    for (var i = 0; i < hours.length; i++) {
      if (!_isWet(hours[i])) continue;
      if (start != null && i - end > 1) {
        spells.add(WetSpell._(hours, start, end));
        start = null;
      }
      start ??= i;
      end = i + 1;
    }
    if (start != null) spells.add(WetSpell._(hours, start, end));
    return spells;
  }

  /// Leaves out hours with only a slight chance of a few drops.
  static bool _isWet(HourlyWeather hour) =>
      hour.condition.kind.isWet &&
      ((hour.precipitationProbability ?? 100) >= 25 ||
          hour.precipitation >= 0.5);

  /// The hours this spell was found in.
  final List<HourlyWeather> hours;

  /// Index of the first wet hour.
  final int start;

  /// Index after the last wet hour.
  final int end;

  int get length => end - start;

  /// Whether the spell may go on after the last of [hours].
  bool get isOpen => end == hours.length;

  DateTime get startTime => hours[start].time;
  DateTime get endTime => hours[end - 1].time.add(const Duration(hours: 1));

  Iterable<HourlyWeather> get _wetHours =>
      hours.getRange(start, end).where(_isWet);

  WeatherKind get kind {
    final kinds = [for (final hour in _wetHours) hour.condition.kind];
    if (kinds.contains(WeatherKind.storm)) return WeatherKind.storm;
    final snow = kinds.where((kind) => kind == WeatherKind.snow).length;
    return snow * 2 > kinds.length ? WeatherKind.snow : WeatherKind.rain;
  }

  /// In millimetres.
  double get precipitation =>
      _wetHours.fold(0, (sum, hour) => sum + hour.precipitation);
}
