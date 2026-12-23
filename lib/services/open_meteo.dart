import 'dart:convert';

import 'package:http/http.dart' as http;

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
          'weather_code,is_day',
      'daily':
          'weather_code,temperature_2m_max,temperature_2m_min,'
          'apparent_temperature_max,sunrise,sunset,uv_index_max,'
          'precipitation_sum,wind_speed_10m_max,relative_humidity_2m_mean',
      'timezone': 'auto',
    }),
  );
  return Weather.fromJson(json);
}

/// Finds cities whose name starts with [name].
Future<List<Place>> searchPlaces(String name) async {
  final json = await _get(
    Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name,
      'count': '10',
      'language': 'en',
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
    throw WeatherException(
      'The weather service is not available (status ${response.statusCode}).',
    );
  }
  return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
}
