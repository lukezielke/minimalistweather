import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/models/weather.dart';
import 'package:minimal_weather/models/weather_exception.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/widgets/loading_dots.dart';

import '../weather_fixture.dart';

void main() {
  late DateTime now;
  late List<Completer<WeatherReport>> loads;

  setUpAll(disableFontDownloads);

  setUp(() {
    now = DateTime(2026, 12, 23, 12);
    loads = [];
  });

  WeatherReport report(String city) => WeatherReport(
    city: Future.value(city),
    weather: Weather.fromJson(weatherJson(now)),
    loadedAt: now,
  );

  /// Runs [body] with a clock that shows [now].
  void testHomePage(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1200);
      addTearDown(tester.view.reset);
      await withClock(Clock(() => now), () async {
        await tester.pumpWidget(
          MaterialApp(
            home: HomePage(
              loadReport: () {
                loads.add(Completer());
                return loads.last.future;
              },
            ),
          ),
        );
        await body(tester);
      });
    });
  }

  Future<void> succeed(WidgetTester tester, String city) async {
    loads.last.complete(report(city));
    await tester.pumpAndSettle();
  }

  Future<void> fail(WidgetTester tester, Object error) async {
    loads.last.completeError(error);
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

  testHomePage('shows a loading indicator, then the weather', (tester) async {
    expect(find.byType(LoadingDots), findsOneWidget);

    await succeed(tester, 'Berlin');

    expect(find.byType(LoadingDots), findsNothing);
    expect(find.text('Berlin'), findsOneWidget);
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

  testHomePage('refreshes old weather on page changes', (tester) async {
    await succeed(tester, 'Berlin');
    now = now.add(const Duration(minutes: 11));

    await tester.fling(find.byType(PageView), const Offset(0, -400), 1000);
    await tester.pumpAndSettle();

    expect(loads, hasLength(2));
  });

  testHomePage('does not ask again on resume after a failure', (tester) async {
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

  testHomePage("drops yesterday's weather if a refresh fails", (tester) async {
    await succeed(tester, 'Berlin');
    now = now.add(const Duration(days: 1));
    await resumeApp(tester);

    await fail(tester, Exception('offline'));

    expect(find.text('Berlin'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
}
