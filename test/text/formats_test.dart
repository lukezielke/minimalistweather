import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/text/formats.dart';
import 'package:minimal_weather/text/units.dart';

void main() {
  Formats formats({
    String language = 'en',
    Units units = Units.metric,
    bool uses24Hours = true,
  }) => Formats(languageCode: language, units: units, uses24Hours: uses24Hours);

  test('metric values', () {
    expect(formats().degrees(-0.4), '0°');
    expect(formats().degrees(-3.6), '−4°');
    expect(formats().speed(12.4), '12 km/h');
    expect(formats().rain(0.04), '0 mm');
    expect(formats().rain(0.35), '0.3 mm');
    expect(formats().rain(0.96), '1 mm');
    expect(formats().rain(12.6), '13 mm');
    expect(formats().percent(80), '80%');
  });

  test('German values', () {
    expect(formats(language: 'de').rain(0.4), '0,4 mm');
    expect(formats(language: 'de').percent(80), '80 %');
  });

  test('other units', () {
    final us = formats(
      units: const Units(isFahrenheit: true, isMiles: true, isInches: true),
    );
    expect(us.degrees(-20), '−4°');
    expect(us.degrees(10), '50°');
    expect(us.speed(40), '25 mph');
    expect(us.rain(12.7), '0.50 in');
    expect(us.rain(0.1), '0 in');

    final uk = formats(units: const Units(isMiles: true));
    expect(uk.degrees(10), '10°');
    expect(uk.speed(40), '25 mph');
    expect(uk.rain(12.6), '13 mm');
  });

  test('durations', () {
    const duration = Duration(hours: 7, minutes: 40);
    expect(formats().duration(duration), '7 h 40 min');
    expect(formats(language: 'de').duration(duration), '7 Std. 40 Min.');
    expect(formats().duration(const Duration(hours: 24)), '24 h');
    expect(formats().duration(Duration.zero), '0 h');
  });

  test('times', () {
    String time(int hour, int minute, {required bool uses24Hours}) =>
        formats(uses24Hours: uses24Hours)
            .time(DateTime.utc(2026, 1, 1, hour, minute));
    expect(time(7, 5, uses24Hours: true), '07:05');
    expect(time(7, 5, uses24Hours: false), '7:05 AM');
    expect(time(0, 0, uses24Hours: false), '12 AM');
    expect(time(12, 0, uses24Hours: false), '12 PM');
    expect(time(23, 0, uses24Hours: false), '11 PM');
  });
}
