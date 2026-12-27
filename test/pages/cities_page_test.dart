import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minimal_weather/l10n/app_localizations.dart';
import 'package:minimal_weather/models/place.dart';
import 'package:minimal_weather/models/weather_report.dart';
import 'package:minimal_weather/pages/cities_page.dart';
import 'package:minimal_weather/state/place_weather.dart';
import 'package:minimal_weather/state/places.dart';

import '../weather_fixture.dart';

void main() {
  late List<String> searches;
  late Future<List<Place>> Function(String name) search;
  late List<Place> saved;
  late List<int?> deleted;
  late Places places;
  PlaceWeather? picked;

  setUp(() {
    searches = [];
    saved = [];
    deleted = [];
    picked = null;
    search = (_) async => [vienna];
  });

  Future<void> pump(
    WidgetTester tester, {
    List<Place> cities = const [],
  }) async {
    places = Places(
      loadReport: (_) => Completer<WeatherReport>().future,
      savePlaces: (places) async => saved = places,
      saveReport: (place, report) async {
        if (report == null) deleted.add(place?.id);
      },
    )..restore((places: cities, reports: {}));
    addTearDown(places.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await Navigator.of(context).push(
              MaterialPageRoute<PlaceWeather>(
                builder: (_) => CitiesPage(
                  places: places,
                  shown: places.items.first,
                  search: (name) {
                    searches.add(name);
                    return search(name);
                  },
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets('searches after a pause and saves the picked city', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'Vi');
    await type(tester, 'Vienna ');
    await settle(tester);
    expect(searches, ['Vienna']);
    expect(find.text('Austria'), findsOneWidget);

    await tester.tap(find.text('Austria'));
    await tester.pumpAndSettle();

    expect(picked?.place, vienna);
    expect(saved, [vienna]);
  });

  testWidgets('explains empty and failed searches', (tester) async {
    await pump(tester);
    search = (_) async => [];
    await type(tester, 'Xyz');
    await settle(tester);
    expect(find.text('No city found.'), findsOneWidget);

    search = (_) async => throw Exception('offline');
    await type(tester, 'Xyza');
    await settle(tester);
    expect(find.textContaining('search failed'), findsOneWidget);
  });

  testWidgets('ignores results of an older search', (tester) async {
    await pump(tester);
    final slow = Completer<List<Place>>();
    search = (_) => slow.future;
    await type(tester, 'Vienna');
    await settle(tester);

    search = (_) async => [tokyo];
    await type(tester, 'Tokyo');
    await settle(tester);
    slow.complete([vienna]);
    await tester.pump();

    expect(find.text('Japan'), findsOneWidget);
    expect(find.text('Austria'), findsNothing);
  });

  group('a removed city', () {
    Future<void> remove(WidgetTester tester) async {
      await pump(tester, cities: [vienna, tokyo]);
      await tester.tap(find.byTooltip('Remove Vienna'));
      await tester.pump();
      expect(find.text('Vienna removed'), findsOneWidget);
      expect(saved, [tokyo]);
    }

    testWidgets('can be brought back to its position', (tester) async {
      await remove(tester);
      await tester.pump(const Duration(seconds: 4));
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(seconds: 9));

      expect(saved, [vienna, tokyo]);
      expect(find.byTooltip('Remove Vienna'), findsOneWidget);
    });

    testWidgets('is gone after five seconds', (tester) async {
      await remove(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();

      expect(find.text('Undo'), findsNothing);
      expect(deleted.toSet(), {vienna.id});
      expect(places.removed, isNull);
    });

    testWidgets('is gone when the page closes', (tester) async {
      await remove(tester);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(places.removed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('waits for screen readers', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await remove(tester);
      await tester.pump(const Duration(minutes: 1));

      expect(find.text('Undo'), findsOneWidget);
    });

    testWidgets('can be found and added again', (tester) async {
      await remove(tester);
      await type(tester, 'Vienna');
      await settle(tester);
      await tester.tap(find.text('Austria'));
      await tester.pumpAndSettle();

      expect(saved, [tokyo, vienna]);
      expect(picked?.place, vienna);
    });
  });

  group('holding a city', () {
    Future<void> drag(WidgetTester tester, String name, double dy) async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.text(name)),
      );
      await tester.pump(const Duration(seconds: 1));
      await gesture.moveBy(Offset(0, dy / 2));
      await tester.pump();
      await gesture.moveBy(Offset(0, dy / 2));
      await tester.pumpAndSettle();
      await gesture.up();
      await tester.pumpAndSettle();
    }

    testWidgets('moves it, but never above the location', (tester) async {
      await pump(tester, cities: [vienna, tokyo]);
      await drag(tester, 'Vienna', 100);
      expect(saved, [tokyo, vienna]);

      await drag(tester, 'Vienna', -400);
      expect(saved, [vienna, tokyo]);
      expect(places.items.first.place, isNull);
    });

    testWidgets('works next to a removed city', (tester) async {
      const paris = Place(
        id: 3,
        name: 'Paris',
        region: 'France',
        latitude: 48.9,
        longitude: 2.4,
      );
      await pump(tester, cities: [vienna, tokyo, paris]);
      await tester.tap(find.byTooltip('Remove Tokyo'));
      await tester.pump();
      await drag(tester, 'Paris', -400);
      expect(saved, [paris, vienna]);

      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(saved, [paris, vienna, tokyo]);
    });
  });
}
