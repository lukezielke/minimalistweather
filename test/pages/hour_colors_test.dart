import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/day_page.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/theme/sky_palette.dart';
import 'package:minimal_weather/widgets/hourly_chart.dart';
import 'package:minimal_weather/widgets/sky_page.dart';

import '../weather_fixture.dart';

/// The colour of a page follows the hour that is picked on its timeline.
void main() {
  // Wednesday at noon. The sun is up from 8 to 16, and it is cloudy, with rain
  // in the evening and on Thursday morning.
  final now = DateTime.utc(2026, 12, 23, 12);
  final weather = weatherOf(
    weatherJson(now, codes: during(63, [(18, 22), (24 + 9, 24 + 11)])),
  );
  final half = SkyPage.fadeDuration ~/ 2;

  Color background(WidgetTester tester) => tester
      .widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(SkySurface).last,
              matching: find.byType(ColoredBox),
            )
            .first,
      )
      .color;

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 850);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: reduceMotion);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomePage(
          loadReport: (_) async => WeatherReport(
            city: Future.value('Berlin'),
            weather: weather,
            loadedAt: now,
          ),
          readSaved: () async =>
              (places: <Place>[], reports: <int?, SavedReport>{}),
          writePlaces: (_) async {},
          writeReport: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Next 24 hours'));
    await tester.pumpAndSettle();
  }

  /// Taps the hour at [index] and starts the fade.
  Future<void> pick(WidgetTester tester, int index) async {
    final chart = tester.getRect(
      find.descendant(
        of: find.descendant(
          of: find.byType(HourlyChart).last,
          matching: find.byType(GestureDetector),
        ),
        matching: find.byType(CustomPaint),
      ),
    );
    await tester.tapAt(chart.topLeft + Offset(chart.width * index / 23, 40));
    await tester.pump();
  }

  void testColors(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(now), () => body(tester)),
      );

  testColors('fades to the weather of the picked hour', (tester) async {
    await pump(tester);
    // Untouched, the page has the colour of the rain ahead.
    expect(background(tester), SkyPalette.rainDay.background);

    await pick(tester, 6);
    expect(find.text('18:00, 80% rain'), findsOneWidget);
    expect(background(tester), SkyPalette.rainDay.background);
    await tester.pump(half);
    expect(
      background(tester),
      isNot(
        anyOf(SkyPalette.rainDay.background, SkyPalette.rainNight.background),
      ),
    );
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.rainNight.background);

    await pick(tester, 11);
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.cloudyNight.background);

    await pick(tester, 0);
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.cloudyDay.background);
  });

  testColors('an interrupted fade continues without a jump', (tester) async {
    await pump(tester);
    await pick(tester, 6);
    await tester.pump(half);
    final interrupted = background(tester);

    await pick(tester, 0);
    expect(background(tester), interrupted);
    await tester.pump(const Duration(milliseconds: 16));
    expect(contrastOf(background(tester), interrupted), lessThan(1.1));
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.cloudyDay.background);
  });

  testColors('no colour jumps, even if the fade turns around', (tester) async {
    Color text() => tester.widget<Text>(find.text('Next days')).style!.color!;
    double distance(Color a, Color b) => [
      (a.r - b.r).abs(),
      (a.g - b.g).abs(),
      (a.b - b.b).abs(),
    ].reduce(math.max);

    await pump(tester);
    for (final frames in [120, 38, 45, 50, 42, 120]) {
      // Between a rainy night and a cloudy day.
      await pick(tester, background(tester).computeLuminance() > 0.2 ? 6 : 0);
      for (var i = 0; i < frames; i++) {
        final before = (background(tester), text());
        await tester.pump(const Duration(milliseconds: 16));
        expect(distance(background(tester), before.$1), lessThan(0.03));
        expect(distance(text(), before.$2), lessThan(0.12));
      }
    }
  });

  testColors('returns to now at the top', (tester) async {
    await pump(tester);
    await pick(tester, 6);
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.rainNight.background);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, 1500),
    );
    await tester.pumpAndSettle();

    expect(background(tester), SkyPalette.rainDay.background);
    expect(find.text('Now, 5% rain'), findsOneWidget);
  });

  testColors('works on the page of a day', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.text('Thursday'));
    await tester.tap(find.text('Thursday'));
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsOneWidget);
    expect(background(tester), SkyPalette.rainDay.background);

    await pick(tester, 20);
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.cloudyNight.background);
    // All text changes too, not only the text of the timeline.
    for (final text in ['Thursday', 'Daylight']) {
      final style = tester.widget<Text>(find.text(text)).style!;
      expect(
        style.color,
        anyOf(
          SkyPalette.cloudyNight.text,
          SkyPalette.cloudyNight.secondaryText,
        ),
      );
    }

    // Swiping away and back forgets the picked hour.
    for (final dx in [-350.0, -350.0, 350.0, 350.0]) {
      await tester.dragFrom(const Offset(200, 120), Offset(dx, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('Thursday'), findsOneWidget);
    expect(background(tester), SkyPalette.rainDay.background);
  });

  testColors('changes at once with reduced motion', (tester) async {
    await pump(tester, reduceMotion: true);
    await pick(tester, 6);
    expect(background(tester), SkyPalette.rainNight.background);
  });
}
