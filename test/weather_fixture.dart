import 'dart:async';

import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Leaves font downloads pending, so widget tests run offline with the test
/// font.
void disableFontDownloads() {
  GoogleFonts.config.httpClient = MockClient(
    (_) => Completer<http.Response>().future,
  );
}

/// An Open-Meteo response with seven days of data, starting at [today].
Map<String, dynamic> weatherJson(DateTime today) {
  DateTime day(int i, [int hour = 0, int minute = 0]) =>
      DateTime(today.year, today.month, today.day + i, hour, minute);
  String iso(DateTime time) => time.toIso8601String().substring(0, 16);

  return {
    'hourly': {
      'time': [for (var i = 0; i < 168; i++) iso(day(0, i))],
      'temperature_2m': <num>[for (var i = 0; i < 168; i++) i + 0.5],
      'precipitation_probability': <int?>[for (var i = 0; i < 168; i++) 40],
      'weather_code': [for (var i = 0; i < 168; i++) 3],
      'is_day': [
        for (var i = 0; i < 168; i++) i % 24 >= 8 && i % 24 < 16 ? 1 : 0,
      ],
    },
    'daily': {
      'time': [for (var i = 0; i < 7; i++) iso(day(i)).substring(0, 10)],
      'weather_code': [for (var i = 0; i < 7; i++) 63],
      'temperature_2m_max': [for (var i = 0; i < 7; i++) i + 20.0],
      'temperature_2m_min': [for (var i = 0; i < 7; i++) i - 5.0],
      'sunrise': [for (var i = 0; i < 7; i++) iso(day(i, 8, 15))],
      'sunset': [for (var i = 0; i < 7; i++) iso(day(i, 15, 55))],
      'uv_index_max': <double?>[for (var i = 0; i < 7; i++) 0.8],
      'precipitation_sum': [for (var i = 0; i < 7; i++) 1.2],
    },
  }.map((key, value) => MapEntry(key, <String, dynamic>{...value}));
}
