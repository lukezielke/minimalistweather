import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/sun_path.dart';
import 'package:minimal_weather/models/weather.dart';

import '../weather_fixture.dart';

void main() {
  final today = DateTime.utc(2026, 12, 23);

  /// Three days with these times, of which the second one is [today].
  Weather weather(List<(String, String)> times, {Duration? utcOffset}) {
    final json = weatherJson(
      today.subtract(const Duration(days: 1)),
      utcOffset: utcOffset ?? Duration.zero,
    );
    for (final (i, (sunrise, sunset)) in times.indexed) {
      json['daily']['sunrise'][i] = '2026-12-$sunrise';
      json['daily']['sunset'][i] = '2026-12-$sunset';
    }
    return weatherOf(json);
  }

  final usual = weather([
    ('22T08:00', '22T16:00'),
    ('23T08:00', '23T16:10'),
    ('24T08:10', '24T16:20'),
  ]);

  test('follows the sun by day', () {
    final path = SunPath.at(usual, DateTime.utc(2026, 12, 23, 12, 5));
    expect(path.isDay, isTrue);
    expect(path.start, DateTime.utc(2026, 12, 23, 8));
    expect(path.end, DateTime.utc(2026, 12, 23, 16, 10));
    expect(path.progress, 0.5);
    expect(SunPath.at(usual, DateTime.utc(2026, 12, 23, 8)).progress, 0);
  });

  test('goes from sunset to sunrise at night, across midnight', () {
    final evening = SunPath.at(usual, DateTime.utc(2026, 12, 23, 16, 10));
    expect(evening.isDay, isFalse);
    expect(evening.progress, 0);
    expect(evening.start, DateTime.utc(2026, 12, 23, 16, 10));
    expect(evening.end, DateTime.utc(2026, 12, 24, 8, 10));

    final morning = SunPath.at(usual, DateTime.utc(2026, 12, 23));
    expect(morning.start, DateTime.utc(2026, 12, 22, 16));
    expect(morning.end, DateTime.utc(2026, 12, 23, 8));
    expect(morning.progress, 0.5);
  });

  test('uses the time at the place', () {
    final path = SunPath.at(
      weather([
        ('22T08:00', '22T16:00'),
        ('23T08:00', '23T16:00'),
      ], utcOffset: const Duration(hours: 9)),
      DateTime.utc(2026, 12, 23, 3),
    );
    expect(path.isDay, isTrue);
    expect(path.progress, 0.5);
  });

  test('is right if the sun sets after midnight', () {
    final north = weather([('22T02:00', '23T00:40'), ('23T02:00', '24T00:40')]);
    final path = SunPath.at(north, DateTime.utc(2026, 12, 23, 0, 20));
    expect(path.isDay, isTrue);
    expect(path.end, DateTime.utc(2026, 12, 23, 0, 40));
    expect(SunPath.at(north, DateTime.utc(2026, 12, 23, 1)).isDay, isFalse);
  });

  test('knows days without sunrise or sunset', () {
    final night = weather([
      for (final day in [22, 23, 24]) ('${day}T00:00', '${day}T00:00'),
    ]);
    final light = weather([
      for (final day in [22, 23, 24]) ('${day}T00:00', '${day + 1}T00:00'),
    ]);
    for (var hour = 0; hour < 24; hour++) {
      final moment = DateTime.utc(2026, 12, 23, hour);
      final dark = SunPath.at(night, moment);
      expect((dark.isDay, dark.start, dark.end), (false, null, null));
      final bright = SunPath.at(light, moment);
      expect((bright.isDay, bright.start, bright.end), (true, null, null));
    }
    expect(night.daily.first.daylight, Duration.zero);
    expect(SunPath.ofDay(night.daily.first).isDay, isFalse);
    expect(light.daily.first.daylight, const Duration(hours: 24));
    expect(SunPath.ofDay(light.daily.first).start, isNull);
  });

  test('stored forecasts know the hemisphere', () {
    final json = weatherJson(today)..['latitude'] = -33.9;
    final sydney = weatherOf(json);
    expect(sydney.isSouthern, isTrue);
    expect(sydney.toJson().containsKey('latitude'), isFalse);
    expect(weatherOf(sydney.toJson()).isSouthern, isTrue);
    expect(usual.isSouthern, isFalse);
  });
}
