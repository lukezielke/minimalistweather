import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';
import 'package:minimal_weather/models/weather_story.dart';

import '../weather_fixture.dart';

void main() {
  final today = DateTime(2026, 12, 23);

  String next(Map<String, dynamic> json, int hour) {
    final weather = weatherOf(json);
    final moment = DateTime.utc(2026, 12, 23, hour);
    return describeNext(weather.next24Hours(moment), weather.dayAt(moment));
  }

  String day(Map<String, dynamic> json) {
    final weather = weatherOf(json);
    return describeDay(weather.daily[1], weather.hoursOf(weather.daily[1]));
  }

  group('describeNext', () {
    test('rain later today', () {
      expect(
        next(weatherJson(today, codes: during(63, [(16, 22)])), 13),
        'Cloudy for now. Rain from four until ten. Take an umbrella.',
      );
    });

    test('rain right now', () {
      expect(
        next(weatherJson(today, codes: during(63, [(10, 15)])), 13),
        'Rain until three, then cloudy. Take an umbrella.',
      );
      expect(
        next(weatherJson(today, codes: during(63, [(10, 15), (18, 20)])), 13),
        'Rain until three, then dry until six. Take an umbrella.',
      );
    });

    test('the sky changes, but it stays dry', () {
      final json = weatherJson(today, codes: during(0, [(9, 11)]));
      expect(next(json, 9), 'Sunny for now, later cloudy. It stays dry.');
    });

    test('does not name an ambiguous hour far away', () {
      expect(
        next(weatherJson(today, codes: during(63, [(16, 18), (30, 32)])), 17),
        'Rain until six, then cloudy. Take an umbrella.',
      );
    });

    test('several showers', () {
      expect(
        next(weatherJson(today, codes: during(80, [(16, 18), (21, 23)])), 13),
        'Cloudy for now. Rain from four until six and again later. '
        'Take an umbrella.',
      );
    });

    test('a single dry hour does not split the rain', () {
      expect(
        next(weatherJson(today, codes: during(63, [(16, 18), (19, 22)])), 13),
        contains('Rain from four until ten.'),
      );
    });

    test('rain across and after midnight', () {
      expect(
        next(weatherJson(today, codes: during(63, [(20, 28)])), 21),
        'Rain until four, then cloudy. Take an umbrella.',
      );
      expect(
        next(weatherJson(today, codes: during(63, [(26, 29)])), 18),
        contains('Rain from two tonight until five.'),
      );
      expect(
        next(weatherJson(today, codes: during(63, [(31, 34)])), 21),
        contains('Rain from seven tomorrow morning until ten.'),
      );
      expect(
        next(weatherJson(today, codes: during(63, [(24, 27)])), 18),
        contains('Rain from midnight until three.'),
      );
    });

    test('names the part of the day if the hour is ambiguous', () {
      expect(
        next(weatherJson(today, codes: during(63, [(16, 18)])), 2),
        contains('Rain from four in the afternoon until six.'),
      );
    });

    test('no umbrella for rain that is far away', () {
      expect(
        next(weatherJson(today, codes: during(63, [(34, 36)])), 13),
        isNot(contains('umbrella')),
      );
    });

    test('long rain', () {
      expect(
        next(weatherJson(today, codes: during(63, [(8, 40)])), 13),
        'Rain for most of the next 24 hours. Take an umbrella.',
      );
      expect(
        next(weatherJson(today, codes: during(63, [(16, 40)])), 13),
        contains('Rain from four onwards.'),
      );
    });

    test('a little rain, snow and storms', () {
      expect(
        next(
          weatherJson(today, codes: during(51, [(16, 18)]), precipitation: 0.2),
          13,
        ),
        contains('A little rain from four until six.'),
      );
      expect(
        next(
          weatherJson(today, codes: during(73, [(6, 14)]), feelsLike: -7.2),
          9,
        ),
        'Snow until two, then cloudy. '
        'It feels like minus seven, so dress warmly.',
      );
      expect(
        next(weatherJson(today, codes: during(95, [(16, 18)])), 13),
        'Cloudy for now. Thunderstorms from four until six. '
        'Stay indoors if you can.',
      );
    });

    test('dry days and nights', () {
      final sunny = weatherJson(today, otherCode: 0, uvIndex: 8);
      expect(
        next(sunny, 11),
        'Sunny and dry all day. The sun is strong, so use sunscreen.',
      );
      expect(next(sunny, 23), 'A clear, dry night.');
      expect(next(sunny, 6), startsWith('Sunny and dry all day.'));
      expect(
        next(weatherJson(today), 14),
        'Cloudy, but dry for the rest of the day.',
      );
      expect(
        next(weatherJson(today, otherCode: 45), 9),
        'Foggy, but dry all day.',
      );
    });

    test('strong wind', () {
      expect(
        next(weatherJson(today, windSpeed: 45), 9),
        'Cloudy, but dry all day. The wind is strong, so take a jacket.',
      );
    });

    test('ignores improbable rain', () {
      final json = weatherJson(
        today,
        codes: during(61, [(15, 17)]),
        precipitation: 0.2,
      );
      json['hourly']['precipitation_probability'][15] = 10;
      json['hourly']['precipitation_probability'][16] = 10;
      expect(next(json, 13), 'Cloudy, but dry for the rest of the day.');

      // A larger amount is worth mentioning anyway.
      json['hourly']['precipitation'][15] = 2;
      expect(next(json, 13), contains('Rain from three until four.'));
    });

    test('trusts the code if there is no probability', () {
      final json = weatherJson(today, codes: during(61, [(15, 17)]));
      json['hourly']['precipitation_probability'][15] = null;
      json['hourly']['precipitation_probability'][16] = null;
      expect(next(json, 13), contains('Rain from three until five.'));
    });
  });

  group('describeDay', () {
    test('one period of rain', () {
      expect(
        day(weatherJson(today, codes: during(63, [(31, 41)]))),
        'Cloudy, with rain from seven in the morning until five. '
        'Take an umbrella.',
      );
      expect(
        day(weatherJson(today, codes: during(63, [(24, 28)]))),
        'Rain until four in the morning, then cloudy. Take an umbrella.',
      );
      expect(
        day(weatherJson(today, codes: during(63, [(42, 48)]))),
        contains('with rain from six in the evening onwards.'),
      );
      expect(
        day(weatherJson(today, codes: during(63, [(36, 38)]))),
        contains('with rain from noon until two.'),
      );
    });

    test('rain on and off, or most of the day', () {
      expect(
        day(weatherJson(today, codes: during(63, [(30, 32), (38, 41)]))),
        'Cloudy, with rain on and off. Take an umbrella.',
      );
      expect(
        day(weatherJson(today, codes: during(63, [(26, 46)]))),
        'Rain for most of the day. Take an umbrella.',
      );
    });

    test('counts all the rain of the day', () {
      final json = weatherJson(
        today,
        codes: during(63, [(30, 32), (38, 41)]),
        precipitation: 0.3,
      );
      expect(day(json), startsWith('Cloudy, with rain on and off.'));
      json['hourly']['precipitation'][30] = 0;
      json['hourly']['precipitation'][31] = 0;
      expect(day(json), startsWith('Cloudy, with a little rain on and off.'));
    });

    test('text, label and colour agree, whatever the API calls the day', () {
      // A sunny day with a cloudy night is "cloudy" for the API.
      final weather = weatherOf(
        weatherJson(today, codes: during(0, [(32, 40)])),
      );
      final sunny = weather.daily[1];
      final hours = weather.hoursOf(sunny);

      expect(sunny.condition.kind, WeatherKind.cloudy);
      expect(kindOfDay(hours), WeatherKind.clear);
      expect(summarizeDay(sunny, hours), 'Sunny');
      expect(describeDay(sunny, hours), 'Sunny and dry all day.');
    });

    test('a short storm still decides the day', () {
      final weather = weatherOf(
        weatherJson(
          today,
          codes: {
            ...during(61, [(30, 36)]),
            ...during(95, [(40, 41)]),
          },
          dailyCodes: {1: 95},
        ),
      );
      final hours = weather.hoursOf(weather.daily[1]);
      expect(kindOfDay(hours), WeatherKind.storm);
      expect(summarizeDay(weather.daily[1], hours), 'Thunderstorm');
    });

    test('dry days', () {
      expect(day(weatherJson(today, otherCode: 0)), 'Sunny and dry all day.');
      expect(
        day(weatherJson(today, otherCode: 2)),
        'Partly cloudy and dry all day.',
      );
      expect(
        day(weatherJson(today, dailyCodes: {1: 61})),
        'Cloudy, with a slight chance of rain.',
      );
    });
  });

  group('summarizeNext', () {
    String summarize(Map<int, int> codes, int hour) => summarizeNext(
      weatherOf(weatherJson(today, codes: codes))
          .next24Hours(DateTime.utc(2026, 12, 23, hour)),
    );

    test('fits into a list', () {
      expect(summarize({}, 13), 'Dry');
      expect(summarize(during(63, [(16, 22)]), 13), 'Rain from 16:00 to 22:00');
      expect(summarize(during(73, [(6, 14)]), 9), 'Snow until 14:00');
      expect(summarize(during(63, [(6, 60)]), 9), 'Rain');
    });
  });

  test('kindOfNext looks twelve hours ahead', () {
    WeatherKind kind(int from) => kindOfNext(
      weatherOf(weatherJson(today, codes: during(63, [(from, from + 2)])))
          .next24Hours(DateTime.utc(2026, 12, 23, 8)),
    );
    expect(kind(19), WeatherKind.rain);
    expect(kind(21), WeatherKind.cloudy);
  });

  test('has a text for every hour and code', () {
    const codes = [
      ...[0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67],
      ...[71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99],
    ];
    for (final code in codes) {
      for (var hour = 0; hour < 24; hour++) {
        for (final ranges in [
          <(int, int)>[],
          [(0, 168)],
          [(hour, hour + 3)],
          [(hour + 2, hour + 5), (hour + 9, hour + 11)],
          [(hour + 23, hour + 26)],
        ]) {
          final json = weatherJson(today, codes: during(code, ranges));
          for (final text in [next(json, hour), day(json)]) {
            expect(text, matches(RegExp(r'^[A-Z][^.]+\.( [A-Z][^.]+\.)*$')));
          }
        }
      }
    }
  });
}
