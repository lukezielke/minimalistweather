import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_story.dart';
import 'package:minimal_weather/models/weather_warning.dart';
import 'package:minimal_weather/text/english_writer.dart';
import 'package:minimal_weather/text/german_writer.dart';
import 'package:minimal_weather/text/story_writer.dart';
import 'package:minimal_weather/text/units.dart';

import '../weather_fixture.dart';

void main() {
  final loadedAt = DateTime.utc(2026, 12, 23, 12);
  const english = EnglishWriter(Units.metric);
  const german = GermanWriter(Units.metric);

  WeatherWarning? read({
    int code = 52,
    String severity = 'moderate',
    String? expires = '2026-12-23T19:00:00+01:00',
    String headline = '',
    String event = '',
    String responseType = 'prepare',
  }) => WeatherWarning.fromAlert(
    alertJson(
      code: code,
      severity: severity,
      onset: '2026-12-23T13:00:00+01:00',
      expires: expires,
      headlineDe: headline,
      eventDe: event,
      responseType: responseType,
    ),
    loadedAt: loadedAt,
  );

  group('which warnings count', () {
    test('level 2 and up', () {
      expect(read(code: 51, severity: 'minor'), isNull);
      expect(read(code: 22, severity: 'minor'), isNull);
      expect(read(code: 246, severity: 'minor'), isNull);
      expect(read()!.level, 2);
      expect(read(code: 55, severity: 'severe')!.level, 3);
      expect(read(code: 56, severity: 'extreme')!.level, 4);
      expect(read(severity: 'unknown'), isNull);
    });

    test('ice and heat always', () {
      expect(read(code: 84, severity: 'minor'), isNotNull);
      expect(read(code: 247, severity: 'minor'), isNotNull);
    });

    test('no advance notices, tests or cancellations', () {
      expect(
        read(
          code: 55,
          severity: 'severe',
          headline: 'VORABINFORMATION UNWETTER vor ORKANBÖEN',
        ),
        isNull,
      );
      expect(read(code: 99, severity: 'severe'), isNull);
      expect(read(responseType: 'allclear'), isNull);
    });
  });

  test('without an end, it counts for twelve hours', () {
    final warning = read(expires: null)!;
    expect(warning.end, isNull);
    expect(warning.isOverAt(DateTime.utc(2026, 12, 23, 23, 59)), isFalse);
    expect(warning.isOverAt(DateTime.utc(2026, 12, 24)), isTrue);
  });

  test('the most severe comes first, then the earliest', () {
    final start = DateTime.utc(2026, 12, 23, 12);
    final end = DateTime.utc(2026, 12, 24);
    final later = warningOf(start.add(const Duration(hours: 2)), end);
    final sooner = warningOf(start, end);
    final severe = warningOf(end, null, code: 55, severity: 'severe');
    final over = warningOf(DateTime.utc(2026, 12, 23), start, code: 85);
    expect(warningsFrom([later, over, sooner, severe], start), [
      severe,
      sooner,
      later,
    ]);
  });

  test('every known code has a name in both languages', () {
    const codes = [
      ...[33, 34, 36, 38, 40, 41, 42, 44, 45, 46, 48, 49, 52, 53, 54, 55, 56],
      ...[61, 62, 63, 64, 65, 66, 71, 72, 73, 74, 75, 76, 82, 84, 85, 86, 87],
      ...[88, 89, 91, 92, 93, 95, 96, 247, 248],
    ];
    for (final code in codes) {
      final warning = read(code: code, event: 'UNBEKANNT')!;
      expect(german.warning(warning), isNot('Unbekannt'), reason: '$code');
      if (code != 52) {
        expect(
          english.warning(warning),
          isNot('gale-force gusts'),
          reason: '$code',
        );
      }
    }
    expect(german.warning(read(code: 58, event: 'STURM')!), 'Sturm');
  });

  /// The second sentence at [hour] on a Wednesday. All times are in Berlin.
  String tell(
    StoryWriter writer,
    int hour,
    (int day, int hour, int minute) start,
    (int day, int hour, int minute)? end, {
    String severity = 'moderate',
  }) {
    const offset = Duration(hours: 1);
    DateTime at((int, int, int) t) =>
        DateTime.utc(2026, 12, t.$1, t.$2, t.$3).subtract(offset);
    final moment = at((23, hour, 0));
    final story = storyOfNext(
      weatherOf(
        weatherJson(
          DateTime.utc(2026, 12, 23),
          utcOffset: offset,
          // Would be worth saying without a warning.
          windSpeed: 50,
          warnings: [
            warningOf(
              at(start),
              end == null ? null : at(end),
              severity: severity,
            ),
          ],
        ),
      ),
      moment,
      loadedAt: moment,
    );
    return writer.extra(story.extra!);
  }

  test('says until when it applies', () {
    expect(
      tell(english, 13, (23, 10, 0), (23, 18, 0)),
      'Warning: gale-force gusts until six.',
    );
    expect(
      tell(german, 13, (23, 10, 0), (23, 17, 20)),
      'Warnung: Sturmböen bis 18 Uhr.',
    );
    expect(
      tell(english, 8, (23, 7, 0), (23, 22, 0)),
      'Warning: gale-force gusts until ten tonight.',
    );
    expect(
      tell(english, 13, (23, 10, 0), (24, 15, 0)),
      'Warning: gale-force gusts until three tomorrow afternoon.',
    );
    expect(
      tell(german, 13, (23, 10, 0), (24, 15, 0)),
      'Warnung: Sturmböen bis morgen 15 Uhr.',
    );
  });

  test('names the day if it lasts longer than tomorrow', () {
    expect(
      tell(english, 13, (23, 10, 0), (25, 15, 0)),
      'Warning: gale-force gusts until Friday.',
    );
    // Midnight still belongs to Thursday.
    expect(
      tell(german, 13, (23, 10, 0), (25, 0, 0)),
      'Warnung: Sturmböen bis Donnerstag.',
    );
    expect(
      tell(german, 13, (23, 10, 0), (24, 0, 0)),
      'Warnung: Sturmböen bis Mitternacht.',
    );
  });

  test('says when it starts', () {
    expect(
      tell(english, 13, (23, 20, 30), (24, 3, 0)),
      startsWith('Warning: gale-force gusts from eight'),
    );
    expect(
      tell(german, 13, (23, 20, 0), (24, 3, 0)),
      'Warnung: Sturmböen von 20 bis 3 Uhr.',
    );
    expect(
      tell(german, 13, (23, 20, 0), (24, 18, 0)),
      'Warnung: Sturmböen ab 20 Uhr bis morgen 18 Uhr.',
    );
    expect(
      tell(german, 13, (23, 20, 0), (26, 18, 0)),
      'Warnung: Sturmböen ab 20 Uhr bis Samstag.',
    );
    expect(
      tell(german, 13, (23, 20, 0), null),
      'Warnung: Sturmböen ab 20 Uhr.',
    );
    expect(tell(german, 13, (23, 10, 0), null), 'Warnung: Sturmböen.');
  });

  String tellAll(StoryWriter writer, List<WeatherWarning> warnings) =>
      writer.extra(
        storyOfNext(
          weatherOf(weatherJson(loadedAt, warnings: warnings)),
          loadedAt,
          loadedAt: loadedAt,
        ).extra!,
      );

  test('goes on if the next warning takes over', () {
    DateTime at(int hour) => DateTime.utc(2026, 12, 23, hour);
    final first = warningOf(at(8), at(18));
    expect(
      tellAll(german, [warningOf(at(18), at(39)), first]),
      'Warnung: Sturmböen bis morgen 15 Uhr.',
    );
    expect(
      tellAll(german, [warningOf(at(18), null), first]),
      'Warnung: Sturmböen.',
    );
    // A break, or something else.
    for (final other in [
      warningOf(at(19), at(39)),
      warningOf(at(18), at(39), code: 61),
    ]) {
      expect(tellAll(german, [other, first]), 'Warnung: Sturmböen bis 18 Uhr.');
    }
  });

  test('says if it only applies higher up', () {
    final warning = warningOf(
      DateTime.utc(2026, 12, 23, 8),
      DateTime.utc(2026, 12, 23, 18),
      descriptionDe:
          'Es treten oberhalb 600 m Sturmböen mit Geschwindigkeiten um 65 km/h '
          '(18 m/s, 35 kn, Bft 8) auf.',
    );
    expect(
      tellAll(german, [warning]),
      'Warnung: Sturmböen oberhalb von 600 Metern bis 18 Uhr.',
    );
    expect(
      tellAll(english, [warning]),
      'Warning: gale-force gusts above 600 metres until six.',
    );
  });

  test('calls severe weather by its name', () {
    expect(
      tell(german, 13, (23, 10, 0), (23, 18, 0), severity: 'severe'),
      startsWith('Unwetterwarnung: '),
    );
    expect(
      tell(english, 13, (23, 10, 0), (23, 18, 0), severity: 'extreme'),
      startsWith('Severe warning: '),
    );
  });

  test('keeps quiet if it is over or far away', () {
    const other = 'The wind is strong, so take a jacket.';
    expect(tell(english, 13, (23, 8, 0), (23, 13, 0)), other);
    expect(tell(english, 13, (24, 1, 0), (24, 9, 0)), other);
  });

  test('strong gusts are enough for the advice about wind', () {
    String at(double gusts) => english.tell(
      storyOfNext(
        weatherOf(weatherJson(loadedAt, windGusts: gusts)),
        loadedAt,
        loadedAt: loadedAt,
      ),
    );
    expect(at(60), contains('The wind is strong'));
    expect(at(59), isNot(contains('The wind is strong')));
  });
}
