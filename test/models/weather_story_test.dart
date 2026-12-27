import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_condition.dart';
import 'package:minimal_weather/models/weather_story.dart';

import 'package:minimal_weather/text/english_writer.dart';
import 'package:minimal_weather/text/german_writer.dart';
import 'package:minimal_weather/text/story_writer.dart';
import 'package:minimal_weather/text/units.dart';

import '../weather_fixture.dart';

void main() {
  final today = DateTime(2026, 12, 23);
  const english = EnglishWriter(Units.metric);
  const german = GermanWriter(Units.metric);

  String next(
    Map<String, dynamic> json,
    int hour, {
    int minute = 0,
    Duration age = const Duration(hours: 1),
    StoryWriter writer = const EnglishWriter(Units.metric),
  }) {
    final moment = DateTime.utc(2026, 12, 23, hour, minute);
    return writer.tell(
      storyOfNext(weatherOf(json), moment, loadedAt: moment.subtract(age)),
    );
  }

  String day(
    Map<String, dynamic> json, {
    StoryWriter writer = const EnglishWriter(Units.metric),
  }) {
    final weather = weatherOf(json);
    return writer.tell(
      storyOfDay(weather.daily[1], weather.hoursOf(weather.daily[1])),
    );
  }

  group('the next hours', () {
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
        'Rain until four in the morning, then cloudy. Take an umbrella.',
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
        next(weatherJson(today, codes: during(63, [(21, 33)])), 15),
        contains('Rain from nine tonight until nine in the morning.'),
      );
      expect(
        next(weatherJson(today, codes: during(63, [(23, 30)])), 14),
        contains('Rain from eleven tonight until six in the morning.'),
      );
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

  group('a day', () {
    test('one period of rain', () {
      expect(
        day(weatherJson(today, codes: during(63, [(31, 41)]))),
        'Cloudy, with rain from seven in the morning until five in the '
        'afternoon. Take an umbrella.',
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
      expect(english.day(sunny.condition, kindOfDay(hours)), 'Sunny');
      expect(english.tell(storyOfDay(sunny, hours)), 'Sunny and dry all day.');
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
      expect(
        english.day(weather.daily[1].condition, kindOfDay(hours)),
        'Thunderstorm',
      );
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

  group('in a list', () {
    String summarize(Map<int, int> codes, int hour) => english.rain(
      firstRain(
        weatherOf(weatherJson(today, codes: codes))
            .next24Hours(DateTime.utc(2026, 12, 23, hour)),
      ),
      (time) => '${time.hour}:00',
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
          for (final writer in [english, german]) {
            for (final text in [
              next(json, hour, writer: writer),
              day(json, writer: writer),
            ]) {
              expect(text, matches(RegExp(r'^[A-Z][^.]+\.( [A-Z][^.]+\.)*$')));
              expect(text, isNot(contains('  ')));
            }
          }
        }
      }
    }
  });

  group('rain to the minute', () {
    /// Quarters of an hour from 13:00, wet in [ranges].
    Map<String, dynamic> json(
      List<(int, int)> ranges, {
      required List<(int, int)> hours,
      int code = 63,
    }) {
      final json = weatherJson(today, codes: during(code, hours));
      json['minutely_15'] = {
        'time': [
          for (var i = 0; i < 24; i++)
            DateTime.utc(
              2026,
              12,
              23,
              13,
              i * 15,
            ).toIso8601String().substring(0, 16),
        ],
        'precipitation': [
          for (var i = 0; i < 24; i++)
            ranges.any((range) => i >= range.$1 && i < range.$2) ? 0.4 : 0,
        ],
      };
      return json;
    }

    const fresh = Duration(minutes: 5);

    test('starts soon', () {
      final soon = json([(3, 12)], hours: [(13, 16)]);
      expect(
        next(soon, 13, minute: 14, age: fresh),
        'Cloudy for now. Rain starts in about 30 minutes and lasts until '
        'four. Take an umbrella.',
      );
      expect(
        next(soon, 13, minute: 14, age: fresh, writer: german),
        'Noch bewölkt. In etwa 30 Minuten beginnt es zu regnen, bis 16 Uhr. '
        'Nimm einen Schirm mit.',
      );
    });

    test('stops soon, but not in a short break', () {
      final soon = json([(0, 3), (5, 8)], hours: [(12, 15)]);
      expect(
        next(soon, 13, minute: 42, age: fresh),
        'Rain stops in about an hour and a half, then cloudy. Take an umbrella.',
      );
      expect(
        next(soon, 14, minute: 43, age: fresh, writer: german),
        'Der Regen hört in etwa 15 Minuten auf, danach bewölkt. '
        'Nimm einen Schirm mit.',
      );
    });

    test('is only told if it is fresh, close and matches the hours', () {
      final soon = json([(3, 12)], hours: [(13, 16)]);
      expect(
        next(soon, 13, minute: 14, age: const Duration(minutes: 31)),
        startsWith('Rain until four'),
      );
      expect(
        next(json([(12, 20)], hours: [(16, 18)]), 13, age: fresh),
        startsWith('Cloudy for now. Rain from four until six.'),
      );
      expect(
        next(json([(3, 12)], hours: []), 13, age: fresh),
        startsWith('Cloudy, but dry'),
      );
    });

    test('storms and snow', () {
      expect(
        next(json([(2, 9)], hours: [(13, 16)], code: 95), 13, age: fresh),
        'Cloudy for now. Thunderstorms start in about 30 minutes and last '
        'until four. Stay indoors if you can.',
      );
      expect(
        next(
          json([(2, 9)], hours: [(13, 16)], code: 73),
          13,
          age: fresh,
          writer: german,
        ),
        'Noch bewölkt. In etwa 30 Minuten beginnt es zu schneien, '
        'bis 16 Uhr.',
      );
    });
  });

  group('at most one extra', () {
    Map<String, dynamic> air({double index = 20, double birch = 0}) => {
      'time': [
        for (var i = 0; i < 48; i++)
          DateTime.utc(2026, 12, 23, i).toIso8601String().substring(0, 16),
      ],
      'european_aqi': List.filled(48, index),
      'birch_pollen': List.filled(48, birch),
      'grass_pollen': List<double?>.filled(48, null),
    };

    test('the most important one wins', () {
      // From the least to the most important, each on top of the others.
      final json = weatherJson(
        DateTime(2026, 12, 22),
        temperaturesMax: {0: 14, 1: 10, 2: 10},
      );
      String text() => next(json, 9).split('. ').last;
      expect(text(), 'Four degrees colder than yesterday.');

      json['air'] = air(birch: 150);
      expect(text(), 'Lots of birch pollen in the air.');

      json['hourly']['wind_speed_10m'][24 + 12] = 45;
      expect(text(), 'The wind is strong, so take a jacket.');

      json['air'] = air(birch: 150, index: 75);
      expect(text(), 'The air is poor right now.');

      json['hourly']['weather_code'][24 + 12] = 63;
      json['hourly']['precipitation_probability'][24 + 12] = 90;
      expect(text(), 'Take an umbrella.');

      json['hourly']['apparent_temperature'][24 + 9] = -5;
      expect(text(), 'It feels like minus five, so dress warmly.');

      json['hourly']['weather_code'][24 + 12] = 95;
      expect(text(), 'Stay indoors if you can.');
    });

    test('compares with tomorrow late in the day', () {
      final json = weatherJson(
        DateTime(2026, 12, 22),
        temperaturesMax: {0: 14, 1: 10, 2: 13},
      );
      expect(next(json, 15), endsWith('Four degrees colder than yesterday.'));
      expect(next(json, 16), endsWith('Tomorrow gets three degrees warmer.'));
      expect(
        next(json, 16, writer: german),
        endsWith('Morgen wird es drei Grad wärmer.'),
      );
    });

    test('small changes are not worth a word', () {
      final json = weatherJson(
        DateTime(2026, 12, 22),
        temperaturesMax: {0: 12, 1: 10, 2: 10},
      );
      expect(next(json, 9), 'Cloudy, but dry all day.');
    });

    test('in Fahrenheit', () {
      const american = EnglishWriter(
        Units(isFahrenheit: true, isMiles: true, isInches: true),
      );
      final json = weatherJson(
        DateTime(2026, 12, 22),
        temperaturesMax: {0: 14, 1: 10, 2: 10},
      );
      expect(
        next(json, 9, writer: american),
        endsWith('Seven degrees colder than yesterday.'),
      );
      expect(
        next(weatherJson(today, feelsLike: -10), 9, writer: american),
        endsWith('It feels like fourteen, so dress warmly.'),
      );
    });
  });

  group('in German', () {
    void expectNext(Map<int, int> codes, int hour, String text) => expect(
      next(weatherJson(today, codes: codes), hour, writer: german),
      startsWith(text),
      reason: 'at $hour',
    );

    test('the next hours', () {
      expectNext(
        during(63, [(16, 22)]),
        13,
        'Noch bewölkt. Regen von 16 bis 22 Uhr. Nimm einen Schirm mit.',
      );
      expectNext(
        during(63, [(10, 15)]),
        13,
        'Regen bis 15 Uhr, danach bewölkt.',
      );
      expectNext(
        during(63, [(10, 15), (18, 20)]),
        13,
        'Regen bis 15 Uhr, danach trocken bis 18 Uhr.',
      );
      expectNext(
        during(80, [(16, 18), (21, 23)]),
        13,
        'Noch bewölkt. Regen von 16 bis 18 Uhr und später noch einmal.',
      );
      expectNext(
        during(63, [(26, 29)]),
        18,
        'Noch bewölkt. Regen heute Nacht von 2 bis 5 Uhr.',
      );
      expectNext(
        during(63, [(31, 34)]),
        21,
        'Noch bewölkt. Regen morgen von 7 bis 10 Uhr.',
      );
      expectNext(
        during(63, [(20, 24)]),
        13,
        'Noch bewölkt. Regen von 20 Uhr bis Mitternacht.',
      );
      expectNext(during(63, [(16, 40)]), 13, 'Noch bewölkt. Regen ab 16 Uhr.');
      expectNext(
        during(63, [(8, 40)]),
        13,
        'In den nächsten 24 Stunden meist Regen.',
      );
      expectNext(
        during(0, [(9, 11)]),
        9,
        'Noch sonnig, später bewölkt. Es bleibt trocken.',
      );
      expectNext(during(0, [(0, 60)]), 23, 'Eine klare, trockene Nacht.');
      expectNext(during(0, [(0, 60)]), 9, 'Den ganzen Tag sonnig und trocken.');
      expectNext({}, 14, 'Heute weiterhin bewölkt, aber trocken.');
    });

    test('a day', () {
      String text(Map<int, int> codes) =>
          day(weatherJson(today, codes: codes), writer: german);
      expect(
        text(during(63, [(31, 41)])),
        startsWith('Bewölkt, Regen von 7 bis 17 Uhr.'),
      );
      expect(
        text(during(63, [(42, 48)])),
        startsWith('Bewölkt, Regen ab 18 Uhr.'),
      );
      expect(
        text(during(63, [(30, 32), (38, 41)])),
        startsWith('Bewölkt, immer wieder Regen.'),
      );
      expect(
        text(during(63, [(26, 46)])),
        startsWith('Fast den ganzen Tag Regen.'),
      );
      expect(
        day(weatherJson(today, dailyCodes: {1: 95}), writer: german),
        'Bewölkt, vielleicht ein Gewitter.',
      );
    });

    test('in a list', () {
      String text(Map<int, int> codes) => german.rain(
        firstRain(
          weatherOf(weatherJson(today, codes: codes))
              .next24Hours(DateTime.utc(2026, 12, 23, 13)),
        ),
        (time) => '${time.hour}:00',
      );
      expect(text({}), 'Trocken');
      expect(text(during(63, [(16, 22)])), 'Regen von 16:00 bis 22:00');
      expect(text(during(73, [(16, 60)])), 'Schnee ab 16:00');
    });
  });
}
