import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_exception.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/models/weather_warning.dart';
import 'package:minimal_weather/pages/home_page.dart';
import 'package:minimal_weather/services/saved_reports.dart';
import 'package:minimal_weather/state/app_settings.dart';
import 'package:minimal_weather/theme/sky_palette.dart';
import 'package:minimal_weather/widgets/sky_page.dart';

import '../weather_fixture.dart';

typedef _Load = ({Place? place, Completer<WeatherReport> result});

void main() {
  late DateTime now;
  late List<_Load> loads;
  late List<Place> stored;
  late Map<int?, SavedReport> storedReports;

  setUp(() {
    now = DateTime.utc(2026, 12, 23, 12);
    loads = [];
    stored = [];
    storedReports = {};
  });

  WeatherReport report(String city, {List<WeatherWarning>? warnings}) =>
      WeatherReport(
        city: Future.value(city),
        weather: weatherOf(
          weatherJson(
            now,
            codes: during(63, [(16, 22)]),
            dailyCodes: {3: 0},
            warnings: warnings,
          ),
        ),
        loadedAt: now,
      );

  Future<void> writeReport(Place? place, SavedReport? report) async {
    if (report == null) {
      storedReports.remove(place?.id);
    } else {
      storedReports[place?.id] = report;
    }
  }

  Widget app({SavedState? saved, Key? key}) => SettingsScope(
    key: key,
    child: Builder(
      builder: (context) => MaterialApp(
        locale: SettingsScope.of(context).language.locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HomePage(
          saved: saved,
          readSaved: () async =>
              (places: [...stored], reports: {...storedReports}),
          loadReport: (place) {
            loads.add((place: place, result: Completer()));
            return loads.last.result.future;
          },
          writePlaces: (places) async => stored = places,
          writeReport: writeReport,
        ),
      ),
    ),
  );

  /// Runs [body] with a clock that shows [now].
  void testHomePage(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 850);
      addTearDown(tester.view.reset);
      await withClock(Clock(() => now), () async {
        await tester.pumpWidget(app());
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
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group('official warnings', () {
    final warning = warningOf(
      DateTime.utc(2026, 12, 23, 10),
      DateTime.utc(2026, 12, 23, 18),
    );
    final line = find.textContaining('Warning: gale-force gusts until six');

    Future<void> load(WidgetTester tester, WeatherReport report) async {
      loads.last.result.complete(report);
      await tester.pumpAndSettle();
    }

    Future<void> reloadWithoutWarnings(WidgetTester tester, String city) async {
      now = now.add(const Duration(hours: 1));
      await resumeApp(tester);
      await load(tester, report(city));
    }

    testHomePage('replace the advice and open their page', (tester) async {
      await load(tester, report('Berlin', warnings: [warning]));
      expect(
        find.text('Cloudy for now. Rain from four until ten.'),
        findsOneWidget,
      );
      expect(find.textContaining('umbrella'), findsNothing);

      await tester.tap(line);
      await tester.pumpAndSettle();
      expect(find.text('Gale-force gusts'), findsOneWidget);
      expect(
        find.text('Level 2 of 4\nWednesday, 10:00 – 18:00'),
        findsOneWidget,
      );
      expect(find.text('Secure free-standing objects.'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Back to Berlin'));
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
    });

    testHomePage('stay until they are over if updating fails', (tester) async {
      await load(tester, report('Berlin', warnings: [warning]));
      await reloadWithoutWarnings(tester, 'Berlin');
      expect(line, findsOneWidget);

      now = DateTime.utc(2026, 12, 23, 18);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(line, findsNothing);
    });

    testHomePage('do not move along to another city', (tester) async {
      await load(tester, report('Berlin', warnings: [warning]));
      await reloadWithoutWarnings(tester, 'Hamburg');
      expect(line, findsNothing);
    });

    testHomePage('disappear if they were withdrawn', (tester) async {
      await load(tester, report('Berlin', warnings: [warning]));
      now = now.add(const Duration(hours: 1));
      await resumeApp(tester);
      await load(tester, report('Berlin', warnings: const []));
      expect(line, findsNothing);
    });
  });

  group('current location', () {
    double opacityOf(WidgetTester tester, String text) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testHomePage('says that it is loading only after a while', (tester) async {
      const text = 'Looking at the sky…';
      expect(find.text('My location'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 900));
      expect(opacityOf(tester, text), 0);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 700));
      expect(opacityOf(tester, text), 1);

      await succeed(tester, 'Berlin');

      expect(find.text(text), findsNothing);
      expect(find.text('Berlin'), findsOneWidget);
      expect(
        find.text(
          'Cloudy for now. Rain from four until ten. Take an umbrella.',
        ),
        findsOneWidget,
      );
    });

    testHomePage('explains a failure and can try again', (tester) async {
      await fail(tester, const WeatherException(Failure.noPosition));
      expect(
        find.text('Your location could not be determined.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Try again'));
      await tester.pump();
      expect(find.text('Looking at the sky…'), findsOneWidget);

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
      await fail(tester, const WeatherException(Failure.locationDenied));

      await resumeApp(tester);

      expect(loads, hasLength(1));
    });

    testHomePage("keeps today's weather if a refresh fails", (tester) async {
      await succeed(tester, 'Berlin');
      now = now.add(const Duration(hours: 1));
      await resumeApp(tester);

      await fail(tester, Exception('offline'));

      expect(find.text('Berlin'), findsOneWidget);
      expect(find.textContaining('Updated'), findsNothing);
    });

    testHomePage('tells the age of old weather if a refresh fails', (
      tester,
    ) async {
      await succeed(tester, 'Berlin');
      final loaded = now.toLocal();
      final time =
          '${'${loaded.hour}'.padLeft(2, '0')}:'
          '${'${loaded.minute}'.padLeft(2, '0')}';
      now = now.add(const Duration(minutes: 61));
      await resumeApp(tester);
      expect(find.textContaining('Updated'), findsNothing);
      await fail(tester, Exception('offline'));
      expect(
        find.textContaining(RegExp('^Updated .*at $time')),
        findsOneWidget,
      );

      now = now.add(const Duration(hours: 22));
      await resumeApp(tester);
      await fail(tester, Exception('offline'));
      expect(find.text('Updated yesterday at $time'), findsOneWidget);

      await resumeApp(tester);
      await succeed(tester, 'Berlin');
      expect(find.textContaining('Updated'), findsNothing);
    });

    testHomePage('offers the settings and tries again afterwards', (
      tester,
    ) async {
      final geolocator = GeolocatorPlatform.instance = _FakeGeolocator();
      await fail(tester, const WeatherException(Failure.locationOff));
      expect(find.text('Try again'), findsNothing);

      await tester.tap(find.text('Open settings'));
      expect(geolocator.opened, ['location']);
      await resumeApp(tester);
      expect(loads, hasLength(2));

      await fail(tester, const WeatherException(Failure.locationBlocked));
      // Only once per visit to the settings.
      await resumeApp(tester);
      expect(loads, hasLength(2));
      await tester.tap(find.text('Open settings'));
      expect(geolocator.opened, ['location', 'app']);
    });

    testHomePage('offers to choose a city after a failure', (tester) async {
      await fail(tester, Exception('offline'));

      await tester.tap(find.text('Choose a city'));
      await tester.pumpAndSettle();

      expect(find.text('Search for a city'), findsOneWidget);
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

  group('saved weather', () {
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

    /// Starts the app again after [age], with what it stored before.
    Future<void> restart(WidgetTester tester, Duration age) async {
      stored = [vienna];
      storedReports[vienna.id] = (
        city: 'Vienna',
        weather: report('Vienna').weather,
        loadedAt: now,
      );
      await succeed(tester, 'Berlin');
      now = now.add(age);
      loads.clear();
      await tester.pumpWidget(
        app(
          key: UniqueKey(),
          saved: (places: [...stored], reports: {...storedReports}),
        ),
      );
    }

    testHomePage('is there in the first frame, then updated', (tester) async {
      await restart(tester, const Duration(hours: 5));
      expect(find.text('Berlin'), findsOneWidget);
      expect(find.text('10°'), findsWidgets);
      expect(find.textContaining('Rain until ten'), findsOneWidget);
      expect(loads, hasLength(1));
      // Fades from the colour of the start screen.
      expect(background(tester), SkyPalette.neutral.background);
      await tester.pumpAndSettle();
      expect(background(tester), SkyPalette.rainNight.background);

      loads.last.result.complete(
        WeatherReport(
          city: Future.value('Potsdam'),
          weather: weatherOf(weatherJson(now, temperatures: {17: 14})),
          loadedAt: now,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // The old and new weather fade over.
      expect(find.textContaining('Rain until ten'), findsOneWidget);
      expect(find.text('Potsdam'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.textContaining('Rain until ten'), findsNothing);
      expect(background(tester), SkyPalette.cloudyNight.background);
      expect(storedReports[null]!.city, 'Potsdam');
    });

    testHomePage('is not loaded again within ten minutes', (tester) async {
      await restart(tester, const Duration(minutes: 9));
      await tester.pumpAndSettle();
      expect(loads, isEmpty);
    });

    testHomePage('is not shown after a day', (tester) async {
      await restart(tester, const Duration(hours: 24));
      expect(find.text('My location'), findsOneWidget);
      expect(loads, hasLength(1));
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testHomePage('is there at once when swiping to a city', (tester) async {
      await restart(tester, const Duration(hours: 5));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(const Offset(300, 200));
      await gesture.moveBy(const Offset(-30, 0));
      await gesture.moveBy(const Offset(-100, 0));
      await tester.pump();
      expect(find.text('Vienna'), findsOneWidget);
      expect(background(tester), SkyPalette.rainNight.background);
      await gesture.up();
      await tester.pumpAndSettle();
    });

    testHomePage('is not shown gradually with reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pump();
      await restart(tester, const Duration(hours: 5));
      expect(background(tester), SkyPalette.rainNight.background);
    });
  });

  testHomePage('follows the settings, not the phone', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('de', 'DE')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pump();
    await succeed(tester, 'Berlin');
    expect(find.text('Thursday'), findsOneWidget);

    await tester.tap(find.text('Berlin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    // The city is loaded again, for its German name.
    expect(loads, hasLength(2));
    await succeed(tester, 'Berlin');
    for (final option in ['°F', 'mph', 'in']) {
      await tester.tap(find.text(option));
    }
    await tester.pumpAndSettle();
    expect(appSettings.value.toJson(), {
      'language': 'de',
      'fahrenheit': true,
      'miles': true,
      'inches': true,
      'message_minutes': null,
    });

    await tester.tap(find.bySemanticsLabel('Zurück'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fertig'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Noch bewölkt. Regen von 16 bis 22 Uhr. Nimm einen Schirm mit.',
      ),
      findsOneWidget,
    );
    expect(find.text('Donnerstag'), findsOneWidget);
    expect(find.text('50°'), findsOneWidget);
    expect(find.text('Westwind'), findsOneWidget);
    expect(find.text('7 mph'), findsOneWidget);
    expect(find.text('0,05 in'), findsOneWidget);
  });

  testHomePage('keeps the minutes right while it is open', (tester) async {
    await succeed(tester, 'Berlin');
    now = now.add(const Duration(hours: 5));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rain until ten'), findsOneWidget);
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
      expect(find.text('7 h 40 min'), findsOneWidget);
      expect(find.text('Sunrise'), findsOneWidget);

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
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomePage(
            loadReport: (place) {
              loads.add((place: place, result: Completer()));
              return loads.last.result.future;
            },
            readSaved: () async => (places: stored, reports: storedReports),
            writePlaces: (_) async {},
            writeReport: writeReport,
          ),
        ),
      );
      await tester.pump();
      // A failing location doesn't affect the cities.
      await fail(tester, const WeatherException(Failure.noPosition));

      await swipe(tester, -300);
      expect(loads.last.place, vienna);
      await succeed(tester, 'Vienna');
      expect(find.text('Vienna'), findsOneWidget);

      await swipe(tester, 300);
      expect(
        find.text('Your location could not be determined.'),
        findsOneWidget,
      );
    });

    testHomePage('can be picked and removed', (tester) async {
      stored = [vienna, tokyo];
      await tester.pumpWidget(const SizedBox());
      loads.clear();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HomePage(
            loadReport: (place) async {
              loads.add((place: place, result: Completer()));
              return report(place?.name ?? 'Berlin');
            },
            readSaved: () async =>
                (places: [...stored], reports: storedReports),
            writePlaces: (places) async => stored = places,
            writeReport: writeReport,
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

class _FakeGeolocator extends GeolocatorPlatform {
  final opened = <String>[];

  @override
  Future<bool> openLocationSettings() async {
    opened.add('location');
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    opened.add('app');
    return true;
  }
}
