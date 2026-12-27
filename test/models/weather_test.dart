import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather.dart';

import '../weather_fixture.dart';

void main() {
  final today = DateTime(2026, 12, 23);

  group('Weather.fromJson', () {
    test('parses hourly and daily values', () {
      final weather = weatherOf(weatherJson(today, temperatures: {13: 13.5}));

      expect(weather.hourly, hasLength(168));
      final hour = weather.hourly[13];
      expect(hour.time, DateTime.utc(2026, 12, 23, 13));
      expect(hour.temperature, 13.5);
      expect(hour.feelsLike, 8);
      expect(hour.humidity, 70);
      expect(hour.windSpeed, 12);
      expect(hour.isDay, isTrue);

      expect(weather.daily, hasLength(7));
      final day = weather.daily[1];
      expect(day.date, DateTime.utc(2026, 12, 24));
      expect(day.sunrise, DateTime.utc(2026, 12, 24, 8, 15));
      expect(day.temperatureMax, 21.4);
      expect(day.humidityMean, 72);
    });

    test('accepts whole numbers and missing optional values', () {
      final json = weatherJson(today);
      json['hourly']['temperature_2m'][0] = 0;
      json['hourly']['precipitation'][0] = null;
      json['hourly']['precipitation_probability'][0] = null;
      json['daily']['uv_index_max'][0] = null;
      json['daily']['precipitation_sum'][0] = null;

      final weather = Weather.fromJson(json);

      expect(weather.hourly.first.temperature, 0);
      expect(weather.hourly.first.precipitation, 0);
      expect(weather.hourly.first.precipitationProbability, isNull);
      expect(weather.daily.first.uvIndexMax, isNull);
      expect(weather.daily.first.precipitationSum, 0);
    });
  });

  test('starts at the current hour of the place, not of the device', () {
    final weather = weatherOf(
      weatherJson(DateTime(2026, 12, 24), utcOffset: const Duration(hours: 9)),
    );
    // Still the 23rd in Europe, but already the 24th in Tokyo.
    final moment = DateTime.utc(2026, 12, 23, 17, 59);

    final hours = weather.next24Hours(moment);

    expect(hours.first.time, DateTime.utc(2026, 12, 24, 2));
    expect(hours, hasLength(24));
    expect(weather.dayAt(moment).date, DateTime.utc(2026, 12, 24));
    expect(weather.daysAfter(moment), hasLength(6));
  });

  test('data loaded before midnight is still right after it', () {
    final weather = weatherOf(weatherJson(today));
    final moment = DateTime.utc(2026, 12, 24, 0, 5);

    expect(weather.next24Hours(moment).first.time, DateTime.utc(2026, 12, 24));
    expect(weather.dayAt(moment).date, DateTime.utc(2026, 12, 24));
    expect(weather.daysAfter(moment).first.date, DateTime.utc(2026, 12, 25));
  });

  test('never runs out of hours', () {
    final weather = weatherOf(weatherJson(today));

    expect(weather.next24Hours(DateTime.utc(2027, 2)), hasLength(1));
    expect(weather.next24Hours(DateTime.utc(2026, 2)), hasLength(24));
  });

  test('hoursOf returns the hours of one day', () {
    final weather = weatherOf(weatherJson(today));

    final hours = weather.hoursOf(weather.daily[2]);

    expect(hours, hasLength(24));
    expect(hours.first.time, DateTime.utc(2026, 12, 25));
    expect(hours.last.time, DateTime.utc(2026, 12, 25, 23));
  });

  test('reads forecasts that older versions stored', () {
    final json = weatherJson(today)..remove('minutely_15');

    final weather = Weather.fromJson(json);

    expect(weather.quarters, isEmpty);
    expect(weather.air, isNull);
    expect(weather.dayBefore(DateTime.utc(2026, 12, 23, 9)), isNull);
  });

  test('knows yesterday', () {
    final weather = weatherOf(weatherJson(DateTime(2026, 12, 22)));
    final moment = DateTime.utc(2026, 12, 23, 9);

    expect(weather.dayBefore(moment)?.date, DateTime.utc(2026, 12, 22));
    expect(weather.dayAt(moment).date, DateTime.utc(2026, 12, 23));
    expect(weather.next24Hours(moment).first.time, moment);
  });
}
