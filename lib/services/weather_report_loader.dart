import 'dart:developer';

import 'package:clock/clock.dart';

import '../models/air_quality.dart';
import '../models/place.dart';
import '../models/weather.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import '../state/app_settings.dart';
import 'city.dart';
import 'location.dart';
import 'open_meteo.dart';

/// Loads the weather at [place], or at the device's position if it is null.
///
/// Throws a [WeatherException] for failures the user can act on.
Future<WeatherReport> loadWeatherReport(Place? place) async {
  if (place != null) {
    final weather = await fetchWeatherAndAir(place.latitude, place.longitude);
    return WeatherReport(
      city: Future.value(place.name),
      weather: weather,
      loadedAt: clock.now(),
    );
  }

  final position = await determinePosition();
  final city = fetchCityName(
    position.latitude,
    position.longitude,
    locale: appSettings.value.language.locale,
  );
  final weather = await fetchWeatherAndAir(
    position.latitude,
    position.longitude,
  );
  return WeatherReport(city: city, weather: weather, loadedAt: clock.now());
}

/// Loads the weather, with the air quality if that is available.
Future<Weather> fetchWeatherAndAir(double latitude, double longitude) async {
  final air = _fetchAir(latitude, longitude);
  final weather = await fetchWeather(latitude: latitude, longitude: longitude);
  return weather.withAir(await air);
}

/// The weather is still useful without this, so it never fails or takes long.
Future<AirQuality?> _fetchAir(double latitude, double longitude) async {
  try {
    return await fetchAirQuality(
      latitude: latitude,
      longitude: longitude,
    ).timeout(const Duration(seconds: 3));
  } catch (error, stackTrace) {
    log('Loading the air failed', error: error, stackTrace: stackTrace);
    return null;
  }
}
