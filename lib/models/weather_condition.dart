/// The groups of weather that the app tells apart by colour and wording.
enum WeatherKind {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  rain,
  snow,
  storm;

  /// Whether something falls from the sky.
  bool get isWet => switch (this) {
    rain || snow || storm => true,
    clear || partlyCloudy || cloudy || fog => false,
  };
}

/// How the weather is grouped and described.
class WeatherCondition {
  const WeatherCondition({
    required this.code,
    required this.kind,
    required this.description,
  });

  /// Looks up a WMO weather interpretation code.
  ///
  /// See https://open-meteo.com/en/docs#weather_variable_documentation.
  factory WeatherCondition.fromCode(int code, {bool isDay = true}) {
    final (kind, description) = switch (code) {
      0 => (WeatherKind.clear, isDay ? 'Sunny' : 'Clear'),
      1 => (WeatherKind.clear, isDay ? 'Mostly sunny' : 'Mostly clear'),
      2 => (WeatherKind.partlyCloudy, 'Partly cloudy'),
      3 => (WeatherKind.cloudy, 'Cloudy'),
      45 => (WeatherKind.fog, 'Foggy'),
      48 => (WeatherKind.fog, 'Freezing fog'),
      51 => (WeatherKind.rain, 'Light drizzle'),
      53 => (WeatherKind.rain, 'Drizzle'),
      55 => (WeatherKind.rain, 'Heavy drizzle'),
      56 || 57 => (WeatherKind.rain, 'Freezing drizzle'),
      61 => (WeatherKind.rain, 'Light rain'),
      63 => (WeatherKind.rain, 'Rain'),
      65 => (WeatherKind.rain, 'Heavy rain'),
      66 || 67 => (WeatherKind.rain, 'Freezing rain'),
      71 => (WeatherKind.snow, 'Light snow'),
      73 => (WeatherKind.snow, 'Snow'),
      75 => (WeatherKind.snow, 'Heavy snow'),
      77 => (WeatherKind.snow, 'Snow grains'),
      80 => (WeatherKind.rain, 'Light showers'),
      81 => (WeatherKind.rain, 'Showers'),
      82 => (WeatherKind.rain, 'Heavy showers'),
      85 || 86 => (WeatherKind.snow, 'Snow showers'),
      95 => (WeatherKind.storm, 'Thunderstorm'),
      96 || 99 => (WeatherKind.storm, 'Thunderstorm, hail'),
      _ => throw FormatException('Unknown weather code', code),
    };
    return WeatherCondition(code: code, kind: kind, description: description);
  }

  /// The WMO weather interpretation code.
  final int code;
  final WeatherKind kind;
  final String description;
}
