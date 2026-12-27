import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';

import '../weather_fixture.dart';

/// Overflowing widgets fail these tests by themselves.
void main() {
  final now = DateTime.utc(2026, 12, 23, 13);

  for (final (name, size, textScale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('very large text', const Size(360, 740), 2.0),
    ('a small phone with very large text', const Size(320, 568), 2.0),
    ('landscape', const Size(740, 360), 1.0),
  ]) {
    testWidgets('fits on $name', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final weather = weatherOf(
        weatherJson(
          now,
          codes: during(96, [(18, 20)]),
          dailyCodes: {1: 96},
          temperatures: {13: -22},
          feelsLike: -28,
        ),
      );

      await withClock(Clock.fixed(now), () async {
        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              loadReport: (place) async => WeatherReport(
                city: Future.value(place?.name ?? 'Llanfairpwllgwyngyll'),
                weather: weather,
                loadedAt: now,
              ),
              readSaved: () async =>
                  (places: [vienna, tokyo], reports: <int?, SavedReport>{}),
              writePlaces: (_) async {},
              writeReport: (_, _) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final day = find.text('Thursday');
        await tester.ensureVisible(day);
        await tester.pumpAndSettle();
        await tester.tap(day);
        await tester.pumpAndSettle();
        expect(find.text('Daylight'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel(RegExp('^Back to')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Llanfairpwllgwyngyll'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Llanfairpwllgwyngyll'));
        await tester.pumpAndSettle();
        expect(find.text('Cities'), findsOneWidget);
      });
    });
  }
}
