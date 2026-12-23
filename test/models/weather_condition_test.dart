import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';

void main() {
  const codes = {
    WeatherKind.clear: [0, 1],
    WeatherKind.partlyCloudy: [2],
    WeatherKind.cloudy: [3],
    WeatherKind.fog: [45, 48],
    WeatherKind.rain: [
      ...[51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82],
    ],
    WeatherKind.snow: [71, 73, 75, 77, 85, 86],
    WeatherKind.storm: [95, 96, 99],
  };

  test('knows every documented code', () {
    for (final MapEntry(key: kind, value: codes) in codes.entries) {
      for (final code in codes) {
        for (final isDay in [true, false]) {
          final condition = WeatherCondition.fromCode(code, isDay: isDay);
          expect(condition.kind, kind, reason: 'code $code');
          expect(condition.description, isNotEmpty);
        }
      }
    }
  });

  test('there is no sun at night', () {
    expect(WeatherCondition.fromCode(0).description, 'Sunny');
    expect(WeatherCondition.fromCode(0, isDay: false).description, 'Clear');
  });

  test('rejects unknown codes', () {
    expect(() => WeatherCondition.fromCode(4), throwsFormatException);
  });
}
