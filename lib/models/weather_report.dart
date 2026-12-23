import 'weather.dart';

/// Everything the app shows.
class WeatherReport {
  const WeatherReport({
    required this.city,
    required this.weather,
    required this.loadedAt,
  });

  /// Completes later than the rest, as looking up the name can be slow. Never
  /// fails, but is empty if the name is unknown.
  final Future<String> city;
  final Weather weather;
  final DateTime loadedAt;
}
