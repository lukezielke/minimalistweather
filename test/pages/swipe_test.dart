import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/theme/sky_palette.dart';
import 'package:minimal_weather/widgets/sky_page.dart';

import '../weather_fixture.dart';

/// Moving sideways between pages.
void main() {
  final now = DateTime.utc(2026, 12, 23, 12);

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

  /// It is cloudy here, and there is a thunderstorm in Vienna.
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
          loadReport: (place) async => WeatherReport(
            city: Future.value(place?.name ?? 'Berlin'),
            weather: weatherOf(
              weatherJson(
                now,
                codes: place == null
                    ? during(0, [(24, 48)])
                    : during(95, [(12, 48)]),
              ),
            ),
            loadedAt: now,
          ),
          readSaved: () async =>
              (places: <Place>[vienna], reports: <int?, SavedReport>{}),
          writePlaces: (_) async {},
          writeReport: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void testSwipes(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(
        name,
        (tester) => withClock(Clock.fixed(now), () => body(tester)),
      );

  testSwipes('the colour follows the finger between cities', (tester) async {
    await pump(tester);
    // Loads Vienna, then goes back.
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.stormDay.background);
    await tester.drag(find.byType(PageView), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.cloudyDay.background);

    final gesture = await tester.startGesture(const Offset(390, 200));
    await gesture.moveBy(const Offset(-20, 0));
    var previous = background(tester).computeLuminance();
    for (var i = 0; i < 17; i++) {
      await gesture.moveBy(const Offset(-20, 0));
      await tester.pump(const Duration(milliseconds: 100));
      final color = background(tester);
      expect(color.computeLuminance(), lessThan(previous));
      previous = color.computeLuminance();

      // Both pages have the same colours.
      final colors = {
        for (final text in ['Berlin', 'Vienna'])
          for (final element in find.text(text).evaluate())
            (element.widget as Text).style!.color!,
      };
      expect(colors, hasLength(1));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(background(tester), SkyPalette.stormDay.background);
  });
}
