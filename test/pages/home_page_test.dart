import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_exception.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/widgets/loading_dots.dart';

import '../weather_fixture.dart';

typedef _Load = ({Place? place, Completer<WeatherReport> result});

void main() {
  late DateTime now;
  late List<_Load> loads;
  late List<Place> stored;

  setUp(() {
    now = DateTime.utc(2026, 12, 23, 12);
    loads = [];
    stored = [];
  });

  WeatherReport report(String city) => WeatherReport(
    city: Future.value(city),
    weather: weatherOf(
      weatherJson(now, codes: during(63, [(16, 22)]), dailyCodes: {3: 0}),
    ),
    loadedAt: now,
  );

  /// Runs [body] with a clock that shows [now].
  void testHomePage(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 850);
      addTearDown(tester.view.reset);
      await withClock(Clock(() => now), () async {
        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              loadReport: (place) {
                loads.add((place: place, result: Completer()));
                return loads.last.result.future;
              },
              readPlaces: () async => [...stored],
              writePlaces: (places) async => stored = places,
            ),
          ),
        );
        await tester.pump();
        await body(tester);
      });
    });
  }

  Future<void> succeed(WidgetTester tester, String city) async {
    loads.last.result.complete(report(city));
    await tester.pumpAndSettle();
  }

  Future<void> fail(WidgetTester tester, Object error) async {
    loads.last.result.completeError(error);
    await tester.pumpAndSettle();
  }

  Future<void> resumeApp(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.flingFrom(const Offset(200, 200), Offset(dx, 0), 1200);
    // The loading dots never settle.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group('current location', () {
    testHomePage('shows a loading indicator, then the weather', (tester) async {
      expect(find.byType(LoadingDots), findsOneWidget);

      await succeed(tester, 'Berlin');

      expect(find.byType(LoadingDots), findsNothing);
      expect(find.text('Berlin'), findsOneWidget);
      expect(
        find.text(
          'Cloudy for now. Rain from four until ten. Take an umbrella.',
        ),
        findsOneWidget,
      );
    });

    testHomePage('explains a failure and can try again', (tester) async {
      await fail(tester, const WeatherException('Location is off.'));
      expect(find.text('Location is off.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.byType(LoadingDots), findsOneWidget);

      await succeed(tester, 'Berlin');
      expect(find.text('Berlin'), findsOneWidget);
    });

    testHomePage('hides the details of unexpected errors', (tester) async {
      await fail(tester, Exception('https://example.com/?latitude=52'));

      expect(find.textContaining('latitude'), findsNothing);
      expect(find.textContaining('could not be loaded'), findsOneWidget);
    });

    testHomePage('is still named if its city is unknown', (tester) async {
      await succeed(tester, '');

      expect(find.text('My location'), findsOneWidget);
    });

    testHomePage('refreshes old weather when the app resumes', (tester) async {
      await succeed(tester, 'Berlin');

      now = now.add(const Duration(minutes: 9));
      await resumeApp(tester);
      expect(loads, hasLength(1));

      now = now.add(const Duration(minutes: 2));
      await resumeApp(tester);
      expect(loads, hasLength(2));
      // The old weather stays visible in the meantime.
      expect(find.text('Berlin'), findsOneWidget);

      await succeed(tester, 'Potsdam');
      expect(find.text('Potsdam'), findsOneWidget);
    });

    testHomePage('does not ask again on resume after a failure', (
      tester,
    ) async {
      await fail(tester, const WeatherException('Permission denied.'));

      await resumeApp(tester);

      expect(loads, hasLength(1));
    });

    testHomePage("keeps today's weather if a refresh fails", (tester) async {
      await succeed(tester, 'Berlin');
      now = now.add(const Duration(hours: 1));
      await resumeApp(tester);

      await fail(tester, Exception('offline'));

      expect(find.text('Berlin'), findsOneWidget);
    });

    testHomePage("drops yesterday's weather if a refresh fails", (
      tester,
    ) async {
      await succeed(tester, 'Berlin');
      now = now.add(const Duration(days: 1));
      await resumeApp(tester);

      await fail(tester, Exception('offline'));

      expect(find.text('Try again'), findsOneWidget);
    });

    testHomePage('refreshes when pulled down', (tester) async {
      await succeed(tester, 'Berlin');

      await tester.dragFrom(const Offset(200, 300), const Offset(0, 400));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(loads, hasLength(2));
      expect(find.text('Updating…'), findsOneWidget);

      loads.last.result.complete(report('Berlin'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Updated just now'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Updated just now'), findsNothing);
    });
  });

  group('forecast', () {
    testHomePage('is hidden below the first screen', (tester) async {
      await succeed(tester, 'Berlin');
      expect(
        tester.getTopLeft(find.text('Next 24 hours')).dy,
        greaterThanOrEqualTo(850),
      );

      await tester.tap(find.byTooltip('Show the forecast'));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.text('Next 24 hours')).dy, lessThan(200));
    });

    testHomePage('opens days, which can be swiped', (tester) async {
      await succeed(tester, 'Berlin');
      await tester.scrollUntilVisible(
        find.text('Saturday'),
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saturday'));
      await tester.pumpAndSettle();
      expect(find.text('23°'), findsOneWidget);
      expect(find.text('−2°'), findsOneWidget);
      expect(find.text('Daylight'), findsOneWidget);

      await swipe(tester, -300);
      expect(find.text('Sunday'), findsOneWidget);
      expect(find.text('24°'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back to Berlin'));
      await tester.pumpAndSettle();
      expect(find.text('Daylight'), findsNothing);
      // Still scrolled to the days.
      expect(find.text('Saturday').hitTestable(), findsOneWidget);
    });
  });

  group('cities', () {
    Future<void> openCities(WidgetTester tester, String current) async {
      await tester.tap(find.text(current));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testHomePage('can be swiped and load when shown', (tester) async {
      stored = [vienna];
      // Restored by a new start of the app.
      await tester.pumpWidget(const SizedBox());
      loads.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            loadReport: (place) {
              loads.add((place: place, result: Completer()));
              return loads.last.result.future;
            },
            readPlaces: () async => stored,
            writePlaces: (_) async {},
          ),
        ),
      );
      await tester.pump();
      // A failing location doesn't affect the cities.
      await fail(tester, const WeatherException('Location is off.'));

      await swipe(tester, -300);
      expect(loads.last.place, vienna);
      await succeed(tester, 'Vienna');
      expect(find.text('Vienna'), findsOneWidget);

      await swipe(tester, 300);
      expect(find.text('Location is off.'), findsOneWidget);
    });

    testHomePage('can be picked and removed', (tester) async {
      stored = [vienna, tokyo];
      await tester.pumpWidget(const SizedBox());
      loads.clear();
      await tester.pumpWidget(
        MaterialApp(
          home: HomePage(
            loadReport: (place) async {
              loads.add((place: place, result: Completer()));
              return report(place?.name ?? 'Berlin');
            },
            readPlaces: () async => [...stored],
            writePlaces: (places) async => stored = places,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await openCities(tester, 'Berlin');
      expect(find.byTooltip('Remove Berlin'), findsNothing);
      expect(find.text('Rain from 16:00 to 22:00'), findsNWidgets(2));
      await tester.tap(find.text('Tokyo'));
      await tester.pumpAndSettle();
      expect(find.text('Tokyo'), findsOneWidget);

      // Removing a city before the open one keeps the open one.
      await openCities(tester, 'Tokyo');
      await tester.tap(find.byTooltip('Remove Vienna'));
      await tester.pumpAndSettle();
      expect(stored, [tokyo]);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Tokyo'), findsOneWidget);

      // Removing the open city goes back to the location.
      await openCities(tester, 'Tokyo');
      await tester.tap(find.byTooltip('Remove Tokyo'));
      await tester.pumpAndSettle();
      await resumeApp(tester);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Berlin'), findsOneWidget);
      expect(stored, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });
}
