import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every documented code has existing day and night images', () async {
    const codes = [
      ...[0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67],
      ...[71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99],
    ];
    for (final code in codes) {
      for (final isDay in [true, false]) {
        final condition = WeatherCondition.fromCode(code, isDay: isDay);
        expect(condition.description, isNotEmpty);
        await expectLater(
          rootBundle.load(condition.imagePath),
          completes,
          reason: condition.imagePath,
        );
      }
    }
  });

  test('rejects unknown codes', () {
    expect(() => WeatherCondition.fromCode(4), throwsFormatException);
  });
}
