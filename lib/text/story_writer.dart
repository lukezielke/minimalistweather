import '../models/weather_condition.dart';
import '../models/weather_warning.dart';
import '../models/weather_story.dart';
import 'english_writer.dart';
import 'german_writer.dart';
import 'units.dart';

/// Puts the weather into words. There is one for each language.
abstract class StoryWriter {
  const StoryWriter(this.units);

  factory StoryWriter.forLanguage(String languageCode, Units units) =>
      languageCode == 'de' ? GermanWriter(units) : EnglishWriter(units);

  final Units units;

  /// Tells [story] in one to three short sentences.
  String tell(Story story) => [
    outlook(story.outlook),
    if (story.extra case final value?) extra(value),
  ].join(' ');

  String outlook(Outlook outlook);
  String extra(Extra extra);

  /// Names what [warning] is about, for the middle of a sentence.
  String warning(WeatherWarning warning);

  /// Names wind that comes from [degrees], such as "North-west wind".
  String wind(double degrees);

  /// Names the weather of an hour or day, such as "Light rain".
  String condition(WeatherCondition condition, {bool isDay = true});

  /// Names the weather of a [day] that is mainly of this [kind], which may
  /// not be what the API calls it.
  String day(WeatherCondition day, WeatherKind kind);

  /// Sums up what [firstRain] found in a few words, with times written by
  /// [format].
  String rain(
    ({WeatherKind kind, DateTime? from, DateTime? until})? rain,
    String Function(DateTime time) format,
  );
}

String capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// The index of the closest of eight directions, clockwise from north.
int directionIndex(double degrees) => (degrees / 45).round() % 8;

/// Rounds [minutes] to what somebody would say: five minutes up to three
/// quarters of an hour, then half hours. The second value is the number of
/// half hours, or null.
({int minutes, int? halfHours}) roundMinutes(int minutes) => minutes < 50
    ? (minutes: (minutes / 5).round().clamp(1, 9) * 5, halfHours: null)
    : (minutes: minutes, halfHours: (minutes / 30).round().clamp(2, 4));
