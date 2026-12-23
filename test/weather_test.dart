import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/methods/convert_weathercode.dart';
import 'package:minimal_weather/models/weather.dart';

import 'weather_json.dart';

void main() {
  group('Weather.fromJson', () {
    test('parses hourly and daily values', () {
      final weather = Weather.fromJson(weatherJson(DateTime(2026, 12, 23)));

      expect(weather.hourly, hasLength(168));
      expect(weather.hourly[13].time, DateTime(2026, 12, 23, 13));
      expect(weather.hourly[13].temperature, 13.5);
      expect(weather.hourly[13].isDay, isTrue);
      expect(weather.hourly[23].isDay, isFalse);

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

  test('every weather code has existing day and night images', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const codes = [
      ...[0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67],
      ...[71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99],
    ];
    for (final code in codes) {
      for (final isDay in [true, false]) {
        final condition = convertWeathercode(code, isDay: isDay);
        expect(condition.text, isNotEmpty);
        await expectLater(
          rootBundle.load(condition.imagepath),
          completes,
          reason: condition.imagepath,
        );
      }
    }
    expect(convertWeathercode(0).text, 'Sunny');
    expect(convertWeathercode(0, isDay: false).text, 'Clear');
  });
}
