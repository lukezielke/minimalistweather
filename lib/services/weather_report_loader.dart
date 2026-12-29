import 'dart:developer';

import 'package:clock/clock.dart';

import '../models/place.dart';
import '../models/weather.dart';
import '../models/weather_exception.dart';
import '../models/weather_report.dart';
import '../state/app_settings.dart';
import 'city.dart';
import 'location.dart';
import 'open_meteo.dart';
import 'warnings.dart';

/// Loads the weather at [place], or at the device's position if it is null.
///
/// Throws a [WeatherException] for failures the user can act on.
Future<WeatherReport> loadWeatherReport(Place? place) async {
  if (place != null) {
    final weather = await fetchAllWeather(place.latitude, place.longitude);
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
  final weather = await fetchAllWeather(position.latitude, position.longitude);
  return WeatherReport(city: city, weather: weather, loadedAt: clock.now());
}

/// Loads the weather, with the air quality and warnings if they are available.
Future<Weather> fetchAllWeather(double latitude, double longitude) async {
  final air = _orNull(
    fetchAirQuality(latitude: latitude, longitude: longitude),
  );
  final warnings = _orNull(
    fetchWarnings(latitude: latitude, longitude: longitude),
  );
  final weather = await fetchWeather(latitude: latitude, longitude: longitude);
  return weather.copyWith(air: await air, warnings: await warnings);
}

/// The weather is still useful without these, so they never fail or take long.
Future<T?> _orNull<T>(Future<T> loading) async {
  try {
    return await loading.timeout(const Duration(seconds: 3));
  } catch (error, stackTrace) {
    log('Loading $T failed', error: error, stackTrace: stackTrace);
    return null;
  }
}
