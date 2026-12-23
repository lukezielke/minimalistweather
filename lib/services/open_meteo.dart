import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/weather.dart';
import '../models/weather_exception.dart';

/// Fetches the forecast for [position] from https://open-meteo.com.
Future<Weather> fetchWeather(Position position) async {
  final url = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '${position.latitude}',
    'longitude': '${position.longitude}',
    'hourly': 'temperature_2m,precipitation_probability,weather_code,is_day',
    'daily':
        'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,'
        'uv_index_max,precipitation_sum',
    'timezone': 'auto',
  });

  final response = await http.get(url).timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) {
    throw WeatherException(
      'The weather service is not available (status ${response.statusCode}).',
    );
  }
  return Weather.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
}
