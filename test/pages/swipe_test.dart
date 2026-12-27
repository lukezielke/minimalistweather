import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/day_page.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/theme/sky_palette.dart';
import 'package:minimal_weather/widgets/growing_route.dart';
import 'package:minimal_weather/widgets/sky_page.dart';

import '../weather_fixture.dart';

/// Moving between pages: sideways, and from a day to its page and back.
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

  testSwipes('a day grows out of its row and shrinks back', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.text('Thursday'));
    await tester.pumpAndSettle();
    final row = tester.getCenter(find.text('Thursday')).dy;

    Rect visible() {
      final growth = tester.renderObject<RenderGrowth>(find.byType(Growth));
      return growth.visible;
    }

    await tester.tap(find.text('Thursday'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
    expect(visible().height, lessThan(90));
    expect(visible().top, lessThan(row));
    expect(visible().bottom, greaterThan(row));
    await tester.pumpAndSettle();
    expect(visible(), const Rect.fromLTRB(0, 0, 400, 850));
    expect(background(tester), SkyPalette.clearDay.background);

    // On to Friday, whose row is below.
    await tester.dragFrom(const Offset(350, 120), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Friday'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back to Berlin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 415));
    final friday = tester
        .getCenter(find.text('Friday', skipOffstage: false).first)
        .dy;
    expect(visible().top, lessThan(friday));
    expect(visible().bottom, greaterThan(friday));
    expect(visible().height, lessThan(120));
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsNothing);
  });

  testSwipes('the back gesture moves the page of a day', (tester) async {
    Future<void> back(String method, [double progress = 0]) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(
            method,
            method.startsWith('commit') || method.startsWith('cancel')
                ? null
                : {
                    'touchOffset': [5.0, 300.0],
                    'progress': progress,
                    'swipeEdge': 0,
                  },
          ),
        ),
        (_) {},
      );
      await tester.pump();
    }

    double height() {
      final growth = tester.renderObject<RenderGrowth>(find.byType(Growth));
      return growth.visible.height;
    }

    await pump(tester);
    await tester.ensureVisible(find.text('Thursday'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Thursday'));
    await tester.pumpAndSettle();

    await back('startBackGesture');
    expect(height(), 850);
    await back('updateBackGestureProgress', 0.8);
    expect(height(), lessThan(800));
    await back('cancelBackGesture');
    await tester.pumpAndSettle();
    expect(height(), 850);

    await back('startBackGesture');
    await back('updateBackGestureProgress', 0.8);
    var last = height();
    await back('commitBackGesture');
    // Shrinks on from there, without jumping back first.
    for (var i = 0; i < 10; i++) {
      expect(height(), lessThanOrEqualTo(last));
      last = height();
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsNothing);
    // Everything still works.
    await tester.tap(find.text('Thursday'));
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsOneWidget);
  });

  testSwipes('a day opens at once with reduced motion', (tester) async {
    await pump(tester, reduceMotion: true);
    await tester.ensureVisible(find.text('Thursday'));
    await tester.pump();
    await tester.tap(find.text('Thursday'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Daylight'), findsOneWidget);
    expect(background(tester), SkyPalette.clearDay.background);
  });
}
