import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:http/http.dart' as http;

import '../models/weather_warning.dart';

/// Fetches the official warnings of the German weather service for a position
/// from https://brightsky.dev. There are none outside of Germany.
Future<List<WeatherWarning>> fetchWarnings({
  required double latitude,
  required double longitude,
}) async {
  if (!_mayBeInGermany(latitude, longitude)) return const [];
  final response = await http.get(
    Uri.https('api.brightsky.dev', '/alerts', {
      // Within about a kilometre, which is enough to find the municipality.
      'lat': latitude.toStringAsFixed(2),
      'lon': longitude.toStringAsFixed(2),
    }),
  );
  // Just across the border.
  if (response.statusCode == 404) return const [];
  if (response.statusCode != 200) {
    throw http.ClientException('Status ${response.statusCode}');
  }
  final json = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
  return [
    for (final alert in json['alerts'] as List)
      ?WeatherWarning.fromAlert(
        alert as Map<String, dynamic>,
        loadedAt: clock.now(),
      ),
  ];
}

bool _mayBeInGermany(double latitude, double longitude) =>
    latitude > 47.2 && latitude < 55.1 && longitude > 5.8 && longitude < 15.1;
