import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import '../models/place.dart';
import '../models/weather.dart';
import '../models/weather_exception.dart';

/// Fetches the forecast for a position from https://open-meteo.com.
Future<Weather> fetchWeather({
  required double latitude,
  required double longitude,
}) async {
  final json = await _get(
    Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'hourly':
          'temperature_2m,apparent_temperature,precipitation,'
          'precipitation_probability,relative_humidity_2m,wind_speed_10m,'
          'wind_gusts_10m,wind_direction_10m,weather_code,is_day',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,'
          'apparent_temperature_max,sunrise,sunset,uv_index_max,'
          'precipitation_sum,wind_speed_10m_max,wind_gusts_10m_max,'
          'wind_direction_10m_dominant,relative_humidity_2m_mean',
      'minutely_15': 'precipitation',
      'forecast_minutely_15': '24',
      // To compare today with yesterday.
      'past_days': '1',
      'timezone': 'auto',
    }),
  );
  return Weather.fromJson(json);
}

/// Fetches the air quality and pollen for the same position.
Future<AirQuality> fetchAirQuality({
  required double latitude,
  required double longitude,
}) async {
  final json = await _get(
    Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'hourly': [
        'european_aqi',
        for (final plant in Plant.values) plant.key,
      ].join(','),
      'forecast_days': '3',
      'timezone': 'auto',
    }),
  );
  return AirQuality.fromJson(json['hourly'] as Map<String, dynamic>);
}

/// Finds cities whose name starts with [name].
Future<List<Place>> searchPlaces(
  String name, {
  String languageCode = 'en',
}) async {
  final json = await _get(
    Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name,
      'count': '10',
      'language': languageCode,
    }),
  );
  // There is no list at all if nothing was found.
  final results = json['results'] as List? ?? const [];
  return [
    for (final result in results)
      Place.fromSearchResult(result as Map<String, dynamic>),
  ];
}

Future<Map<String, dynamic>> _get(Uri url) async {
  final response = await http.get(url).timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) {
    log('Status ${response.statusCode} from ${url.host}');
    throw const WeatherException(Failure.serviceDown);
  }
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}
