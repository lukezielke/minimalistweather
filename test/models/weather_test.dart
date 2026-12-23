import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather.dart';

import '../weather_fixture.dart';

void main() {
  group('Weather.fromJson', () {
    test('parses hourly and daily values', () {
      final weather = Weather.fromJson(weatherJson(DateTime(2026, 12, 23)));

      expect(weather.hourly, hasLength(168));
      expect(weather.hourly[13].time, DateTime(2026, 12, 23, 13));
      expect(weather.hourly[13].temperature, 13.5);
      expect(weather.hourly[13].condition.description, 'Cloudy');

      expect(weather.daily, hasLength(7));
      expect(weather.daily[1].date, DateTime(2026, 12, 24));
      expect(weather.daily[1].sunrise, DateTime(2026, 12, 24, 8, 15));
      expect(weather.daily[1].temperatureMax, 21);
    });

    test('accepts whole numbers and missing optional values', () {
      final json = weatherJson(DateTime(2026, 12, 23));
      json['hourly']['temperature_2m'][0] = 0;
      json['hourly']['precipitation_probability'][0] = null;
      json['daily']['uv_index_max'][0] = null;

      final weather = Weather.fromJson(json);

      expect(weather.hourly.first.temperature, 0);
      expect(weather.hourly.first.precipitationProbability, isNull);
      expect(weather.daily.first.uvIndexMax, isNull);
    });
  });

  test('uses night images at night, and day images for whole days', () {
    final json = weatherJson(DateTime(2026, 12, 23));
    json['hourly']['weather_code'] = List.filled(168, 0);
    json['daily']['weather_code'] = List.filled(7, 0);

    final weather = Weather.fromJson(json);

    expect(weather.hourly[13].condition.description, 'Sunny');
    expect(weather.hourly[23].condition.description, 'Clear');
    expect(weather.daily.first.condition.description, 'Sunny');
  });

  test('hourlyFrom starts at the current hour', () {
    final weather = Weather.fromJson(weatherJson(DateTime(2026, 12, 23)));

    DateTime firstHour(DateTime now) => weather.hourlyFrom(now).first.time;

    expect(
      firstHour(DateTime(2026, 12, 23, 17, 59)),
      DateTime(2026, 12, 23, 17),
    );
    // Data loaded shortly before midnight is still right after it.
    expect(firstHour(DateTime(2026, 12, 24, 0, 5)), DateTime(2026, 12, 24));
    expect(firstHour(DateTime(2026, 12, 22)), DateTime(2026, 12, 23));
  });
}
