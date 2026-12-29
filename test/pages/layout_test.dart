import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:minimal_weather/models/settings.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/state/app_settings.dart';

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
    for (final language in Language.values) {
      testWidgets('fits on $name in ${language.label}', (tester) async {
        final texts = await AppLocalizations.delegate.load(language.locale);
        appSettings.value = Settings(language: language);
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
            windSpeed: 88,
            windGusts: 133,
            windDirection: 315,
            warnings: [
              warningOf(
                DateTime.utc(2026, 12, 23, 20),
                DateTime.utc(2026, 12, 25, 18),
                code: 56,
                severity: 'extreme',
              ),
            ],
          ),
        );

        await withClock(Clock.fixed(now), () async {
          await tester.pumpWidget(
            SettingsScope(
              child: MaterialApp(
                locale: language.locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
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
            ),
          );
          await tester.pumpAndSettle();

          final warning = find.textContaining(
            language == Language.german
                ? 'Unwetterwarnung: extreme Orkanböen'
                : 'Severe warning: extreme hurricane-force gusts',
          );
          await tester.ensureVisible(warning);
          await tester.pumpAndSettle();
          // Very large text is taller than the screen.
          await tester.tapAt(tester.getTopLeft(warning) + const Offset(10, 10));
          await tester.pumpAndSettle();
          expect(find.text(texts.warningSource), findsOneWidget);
          await tester.tap(
            find.bySemanticsLabel(texts.backTo('Llanfairpwllgwyngyll')),
          );
          await tester.pumpAndSettle();

          final day = find.text(
            language == Language.german ? 'Donnerstag' : 'Thursday',
          );
          await tester.ensureVisible(day);
          await tester.pumpAndSettle();
          await tester.tap(day);
          await tester.pumpAndSettle();
          expect(find.text(texts.daylight), findsOneWidget);

          await tester.tap(
            find.bySemanticsLabel(texts.backTo('Llanfairpwllgwyngyll')),
          );
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Llanfairpwllgwyngyll'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Llanfairpwllgwyngyll'));
          await tester.pumpAndSettle();
          expect(find.text(texts.cities), findsOneWidget);

          // The list only knows its length once its end is built.
          for (var i = 0; i < 3; i++) {
            await tester.fling(
              find.byType(ReorderableListView),
              const Offset(0, -3000),
              9000,
            );
            await tester.pumpAndSettle();
          }
          // The wide test font leaves the list so little room that only the end
          // of the button is visible.
          await tester.tapAt(
            tester.getBottomLeft(find.text(texts.settings)) +
                const Offset(10, -10),
          );
          await tester.pumpAndSettle();
          expect(find.text(texts.weatherCredit), findsOneWidget);
          await tester.ensureVisible(find.text(texts.licences));
          await tester.pumpAndSettle();
          await tester.tap(find.text(texts.licences));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(LicensePage), findsOneWidget);
        });
      });
    }
  }
}
