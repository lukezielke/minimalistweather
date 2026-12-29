import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/settings.dart';
import 'package:minimal_weather/models/weather_warning.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/text/outside_content.dart';
import 'package:minimal_weather/text/units.dart';
import 'package:minimal_weather/theme/sky_palette.dart';

import '../weather_fixture.dart';

void main() {
  /// Rain from four until ten.
  SavedReport report(
    DateTime loadedAt, {
    String city = 'Berlin',
    Duration utcOffset = Duration.zero,
    List<WeatherWarning>? warnings,
  }) => (
    city: city,
    weather: weatherOf(
      weatherJson(
        DateTime.utc(2026, 12, 23),
        utcOffset: utcOffset,
        codes: during(63, [(16, 22)]),
        temperatures: {16: 4.4},
        warnings: warnings,
      ),
    ),
    loadedAt: loadedAt,
  );

  test('the widget and the message pass on warnings while they apply', () {
    final loadedAt = DateTime.utc(2026, 12, 23, 5);
    final withWarning = report(
      loadedAt,
      warnings: [
        warningOf(
          DateTime.utc(2026, 12, 23, 4),
          DateTime.utc(2026, 12, 23, 14),
        ),
      ],
    );
    final hours =
        widgetContentOf(withWarning, const Settings())['hours'] as List;
    expect(hours[0]['text'], contains('Warning: gale-force gusts until two'));
    expect(hours[0]['short_text'], isNot(contains('Warning')));
    expect(hours[8]['text'], contains('Warning'));
    expect(hours[9]['text'], isNot(contains('Warning')));

    final message = nextMessageOf(
      withWarning,
      const Settings(messageMinutes: 7 * 60),
      DateTime(2026, 12, 23, 6),
    );
    expect(message!.body, contains('Warning: gale-force gusts until two'));
  });

  group('the widget', () {
    final loadedAt = DateTime.utc(2026, 12, 23, 12, 40);
    List<Map<String, dynamic>> hoursOf(Map<String, dynamic> content) =>
        (content['hours'] as List).cast();
    DateTime timeOf(Map<String, dynamic> hour) =>
        DateTime.fromMillisecondsSinceEpoch(hour['from'] as int, isUtc: true);

    test('knows every hour of the next day', () {
      final content = widgetContentOf(report(loadedAt), const Settings());
      final hours = hoursOf(content);

      expect(timeOf(hours.first), DateTime.utc(2026, 12, 23, 12));
      expect(timeOf(hours.last), DateTime.utc(2026, 12, 24, 12));
      expect(hours, hasLength(25));
      expect(
        content['expires'],
        DateTime.utc(2026, 12, 24, 12, 40).millisecondsSinceEpoch,
      );
      expect(
        hours[0]['text'],
        'Cloudy for now. Rain from four until ten. Take an umbrella.',
      );
      expect(
        hours[0]['short_text'],
        'Cloudy for now. Rain from four until ten.',
      );
      expect(hours[4]['temperature'], '4°');
      expect(hours[4]['text'], startsWith('Rain until ten'));
      expect(
        hours[4]['background'],
        SkyPalette.rainNight.background.toARGB32(),
      );
    });

    test('uses the clock at the place', () {
      final hours = hoursOf(
        widgetContentOf(
          report(loadedAt, utcOffset: const Duration(hours: 5, minutes: 30)),
          const Settings(),
        ),
      );
      // It is ten past six in the evening there, and it already rains.
      expect(timeOf(hours.first), DateTime.utc(2026, 12, 23, 12, 30));
      expect(hours.first['text'], startsWith('Rain until ten'));
    });

    test('follows the settings', () {
      final content = widgetContentOf(
        report(loadedAt, city: ''),
        const Settings(
          language: Language.german,
          units: Units(isFahrenheit: true),
        ),
      );
      expect(content['city'], 'Mein Standort');
      expect(content['expired_text'], 'Zum Aktualisieren tippen');
      expect(hoursOf(content)[0]['temperature'], '50°');
      expect(hoursOf(content)[0]['text'], contains('Regen von 16 bis 22 Uhr'));
    });
  });

  group('the morning message', () {
    // The time is that of the phone, wherever these tests run.
    final evening = DateTime(2026, 12, 23, 21, 30);
    const at7 = Settings(messageMinutes: 7 * 60);

    test('comes at the next time that was picked', () {
      final message = nextMessageOf(report(evening), at7, evening)!;
      expect(message.at, DateTime(2026, 12, 24, 7));
      expect(message.title, 'Berlin, 21° / −4°');
      expect(message.body, isNotEmpty);

      final early = DateTime(2026, 12, 24, 6, 59);
      expect(nextMessageOf(report(early), at7, early)!.at, message.at);
    });

    test('does not come without a recent forecast', () {
      final old = evening.subtract(const Duration(hours: 3));
      expect(nextMessageOf(report(old), at7, evening), isNull);
    });

    test('is off by default', () {
      expect(nextMessageOf(report(evening), const Settings(), evening), isNull);
    });

    test('needs no name of the city', () {
      expect(
        nextMessageOf(report(evening, city: ''), at7, evening)!.title,
        '21° / −4°',
      );
    });
  });
}
