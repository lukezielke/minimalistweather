import 'package:clock/clock.dart';

import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import 'city.dart';
import 'location.dart';
import 'open_meteo.dart';

/// Loads the weather at the device's position.
///
/// Throws a [WeatherException] for failures the user can act on.
Future<WeatherReport> loadWeatherReport() async {
  final position = await determinePosition();
  final city = fetchCityName(position);
  final weather = await fetchWeather(position);
  return WeatherReport(city: city, weather: weather, loadedAt: clock.now());
}
