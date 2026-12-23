import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  PlaceWeather? picked;

  setUp(() {
    searches = [];
    saved = [];
    picked = null;
    search = (_) async => [vienna];
  });

  Future<void> pump(WidgetTester tester) async {
    final places = Places(
      loadReport: (_) => Completer<WeatherReport>().future,
      save: (places) async => saved = places,
    );
    addTearDown(places.dispose);
    await tester.pumpWidget(
      MaterialApp(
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
}
