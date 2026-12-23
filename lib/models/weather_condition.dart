/// How the weather is described and pictured.
class WeatherCondition {
  const WeatherCondition({required this.description, required this.imagePath});

  /// Looks up a WMO weather interpretation code.
  ///
  /// See https://open-meteo.com/en/docs#weather_variable_documentation.
  factory WeatherCondition.fromCode(int code, {bool isDay = true}) {
    final entry = _conditions[code];
    if (entry == null) throw FormatException('Unknown weather code', code);

    final description = isDay ? null : entry.nightText;
    final image = isDay ? null : entry.nightImage;
    return WeatherCondition(
      description: description ?? entry.text,
      imagePath: 'assets/images/${image ?? entry.image}.png',
    );
  }

  final String description;
  final String imagePath;
}

class _Condition {
  const _Condition(this.text, this.image, {this.nightText, this.nightImage});

  final String text;
  final String image;

  /// Only set where they differ from the day.
  final String? nightText;
  final String? nightImage;
}

const _conditions = {
  0: _Condition(
    'Sunny',
    'clear-day',
    nightText: 'Clear',
    nightImage: 'clear-night',
  ),
  1: _Condition(
    'Mainly Sunny',
    'clear-day',
    nightText: 'Mainly Clear',
    nightImage: 'clear-night',
  ),
  2: _Condition(
    'Partly Cloudy',
    'partly-cloudy-day',
    nightImage: 'partly-cloudy-night',
  ),
  3: _Condition('Cloudy', 'cloudy'),
  45: _Condition('Foggy', 'fog-day', nightImage: 'fog-night'),
  48: _Condition('Rime Fog', 'fog-day', nightImage: 'fog-night'),
  51: _Condition('Light Drizzle', 'drizzle'),
  53: _Condition('Drizzle', 'drizzle'),
  55: _Condition('Heavy Drizzle', 'extreme-drizzle'),
  56: _Condition('Light Freezing Drizzle', 'sleet'),
  57: _Condition('Freezing Drizzle', 'sleet'),
  61: _Condition('Light Rain', 'rain'),
  63: _Condition('Rain', 'rain'),
  65: _Condition(
    'Heavy Rain',
    'extreme-rain',
    nightImage: 'extreme-night-rain',
  ),
  66: _Condition(
    'Freezing Rain',
    'extreme-sleet',
    nightImage: 'extreme-night-sleet',
  ),
  67: _Condition(
    'Freezing Rain',
    'extreme-sleet',
    nightImage: 'extreme-night-sleet',
  ),
  71: _Condition('Light Snow', 'snow'),
  73: _Condition('Snow', 'snow'),
  75: _Condition(
    'Heavy Snow',
    'extreme-snow',
    nightImage: 'extreme-night-snow',
  ),
  77: _Condition(
    'Snow Grains',
    'extreme-snow',
    nightImage: 'extreme-night-snow',
  ),
  80: _Condition('Light Showers', 'rain'),
  81: _Condition('Showers', 'rain'),
  82: _Condition(
    'Heavy Showers',
    'extreme-rain',
    nightImage: 'extreme-night-rain',
  ),
  85: _Condition('Snow Showers', 'snow'),
  86: _Condition('Snow Showers', 'snow'),
  95: _Condition(
    'Thunderstorm',
    'thunderstorms',
    nightImage: 'thunderstorms-night',
  ),
  96: _Condition(
    'Thunderstorm With Hail',
    'thunderstorms-extreme-snow',
    nightImage: 'thunderstorms-night-extreme-snow',
  ),
  99: _Condition(
    'Thunderstorm With Hail',
    'thunderstorms-extreme-snow',
    nightImage: 'thunderstorms-night-extreme-snow',
  ),
};
