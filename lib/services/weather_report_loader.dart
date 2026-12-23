import 'package:clock/clock.dart';

import '../models/place.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import 'city.dart';
import 'location.dart';
import 'open_meteo.dart';

/// Loads the weather at [place], or at the device's position if it is null.
///
/// Throws a [WeatherException] for failures the user can act on.
Future<WeatherReport> loadWeatherReport(Place? place) async {
  if (place != null) {
    final weather = await fetchWeather(
      latitude: place.latitude,
      longitude: place.longitude,
    );
    return WeatherReport(
      city: Future.value(place.name),
      weather: weather,
      loadedAt: clock.now(),
    );
  }

  final position = await determinePosition();
  final city = fetchCityName(position);
  final weather = await fetchWeather(
    latitude: position.latitude,
    longitude: position.longitude,
  );
  return WeatherReport(city: city, weather: weather, loadedAt: clock.now());
}
