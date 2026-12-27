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

/// The weather of an hour or a day.
class WeatherCondition {
  /// Looks up a WMO weather interpretation [code].
  ///
  /// See https://open-meteo.com/en/docs#weather_variable_documentation.
  factory WeatherCondition.fromCode(int code) =>
      WeatherCondition._(code, switch (code) {
        0 || 1 => WeatherKind.clear,
        2 => WeatherKind.partlyCloudy,
        3 => WeatherKind.cloudy,
        45 || 48 => WeatherKind.fog,
        51 || 53 || 55 || 56 || 57 => WeatherKind.rain,
        61 || 63 || 65 || 66 || 67 || 80 || 81 || 82 => WeatherKind.rain,
        71 || 73 || 75 || 77 || 85 || 86 => WeatherKind.snow,
        95 || 96 || 99 => WeatherKind.storm,
        _ => throw FormatException('Unknown weather code', code),
      });

  const WeatherCondition._(this.code, this.kind);

  final int code;
  final WeatherKind kind;
}
